import Cocoa
import FlutterMacOS
import Security
import os

class MainFlutterWindow: NSWindow {
  private static let minimumWindowSize = NSSize(width: 960, height: 600)

  private var windowChannel: FlutterMethodChannel?
  private var platformChannel: FlutterMethodChannel?
  private let watchChannel = WatchChannel()
  private let cloudKitChannel = CloudKitSyncChannel()
  private let mcpApprovalNotifications = McpApprovalNotifications()
  private var terminationID: UUID?
  private var terminationReplyPending: Bool { terminationID != nil }

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    // Match the theme's surface color so the window does not flash black
    // while the engine renders its first frame. Follows system appearance.
    flutterViewController.backgroundColor = NSColor(name: nil) { appearance in
      let dark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
      return dark
        ? NSColor(red: 0x0E / 255.0, green: 0x11 / 255.0, blue: 0x16 / 255.0, alpha: 1.0)
        : NSColor(red: 0xEE / 255.0, green: 0xF1 / 255.0, blue: 0xF6 / 255.0, alpha: 1.0)
    }
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)
    configureWindowChrome()
    registerWindowChannel(flutterViewController: flutterViewController)
    registerPlatformChannel(flutterViewController: flutterViewController)
    watchChannel.register(with: flutterViewController.engine.binaryMessenger)
    cloudKitChannel.register(with: flutterViewController.engine.binaryMessenger)
    mcpApprovalNotifications.register(with: flutterViewController.engine.binaryMessenger)

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }

  override var canBecomeKey: Bool {
    return true
  }

  override var canBecomeMain: Bool {
    return true
  }

  private func configureWindowChrome() {
    title = "Serlink"
    titleVisibility = .hidden
    titlebarAppearsTransparent = true
    styleMask.insert(.fullSizeContentView)
    isMovableByWindowBackground = false
    isOpaque = true
    minSize = Self.minimumWindowSize
    backgroundColor = .windowBackgroundColor

    standardWindowButton(.closeButton)?.isHidden = true
    standardWindowButton(.miniaturizeButton)?.isHidden = true
    standardWindowButton(.zoomButton)?.isHidden = true
  }

  /// Asks the Dart side whether the app may terminate (Cmd+Q, Dock quit,
  /// logout/shutdown). The Dart side answers through the `replyTerminate`
  /// channel method. The early-startup fallback must not dismiss an active
  /// watch while the user is reading the confirmation dialog.
  func requestApplicationTermination() {
    if terminationReplyPending {
      return
    }
    guard let windowChannel else {
      NSApp.reply(toApplicationShouldTerminate: true)
      return
    }
    let watching = watchChannel.isActive
    if watching {
      NSApp.activate(ignoringOtherApps: true)
      makeKeyAndOrderFront(nil)
    }
    let request = UUID()
    terminationID = request
    windowChannel.invokeMethod("requestTerminate", arguments: nil) { [weak self] _ in
      // Dart replies before returning. A missing handler while a watch is
      // active cancels this quit request rather than ending a live grant.
      guard let self, self.terminationID == request else { return }
      self.completeApplicationTermination(confirmed: !watching && !self.watchChannel.isActive)
    }
    guard !watching else { return }
    DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
      guard let self, self.terminationID == request else { return }
      self.completeApplicationTermination(confirmed: !self.watchChannel.isActive)
    }
  }

  private func completeApplicationTermination(confirmed: Bool) {
    guard terminationReplyPending else { return }
    terminationID = nil
    NSApp.reply(toApplicationShouldTerminate: confirmed)
  }

  private func registerWindowChannel(flutterViewController: FlutterViewController) {
    let channel = FlutterMethodChannel(
      name: "serlink/window",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(FlutterError(
          code: "window_unavailable",
          message: "The app window is unavailable.",
          details: nil
        ))
        return
      }

      switch call.method {
      case "activate":
        NSApp.activate(ignoringOtherApps: true)
        self.makeKeyAndOrderFront(nil)
        if let flutterView = self.contentViewController?.view {
          self.makeFirstResponder(flutterView)
        }
        result(nil)
      case "minimize":
        self.miniaturize(nil)
        result(nil)
      case "toggleMaximize":
        self.zoom(nil)
        result(self.isZoomed)
      case "isMaximized":
        result(self.isZoomed)
      case "close":
        self.close()
        result(nil)
      case "replyTerminate":
        self.completeApplicationTermination(
          confirmed: (call.arguments as? Bool) ?? false
        )
        result(nil)
      case "startDrag":
        if let event = NSApp.currentEvent {
          self.performDrag(with: event)
        }
        result(nil)
      case "setWindowDraggingEnabled":
        self.isMovable = (call.arguments as? Bool) ?? true
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    windowChannel = channel
  }

  private func registerPlatformChannel(flutterViewController: FlutterViewController) {
    let channel = FlutterMethodChannel(
      name: "serlink/platform",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "displayName":
        result(Host.current().localizedName ?? ProcessInfo.processInfo.hostName)
      case "sshAgentLocations":
        DispatchQueue.global(qos: .utility).async {
          let running = NSWorkspace.shared.runningApplications.compactMap(\.bundleURL)
          let locations = Self.sshAgentLocations(running: running)
          DispatchQueue.main.async { result(locations) }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    platformChannel = channel
  }

  // Only public application/signing metadata is read. No provider database,
  // keychain, credentials, private keys or vendor API is consulted.
  private nonisolated static func sshAgentLocations(running: [URL]) -> [String: Any] {
    let manager = FileManager.default
    let home = manager.homeDirectoryForCurrentUser
    var applications = Set(running)
    for root in [URL(fileURLWithPath: "/Applications"), home.appendingPathComponent("Applications")] {
      let contents = (try? manager.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []
      applications.formUnion(contents.filter { $0.pathExtension == "app" })
    }
    let apps = applications.sorted(by: { $0.path < $1.path }).prefix(256)
    @Sendable func locations(_ application: URL) -> [(String, String)] {
      var entries = [(String, String)]()
      guard let bundle = Bundle(url: application), let identifier = bundle.bundleIdentifier,
        !identifier.contains("/"), !identifier.contains("..") else { return entries }
      let name = (bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
        ?? (bundle.object(forInfoDictionaryKey: "CFBundleName") as? String)
        ?? application.deletingPathExtension().lastPathComponent
      let data = home.appendingPathComponent("Library/Containers/\(identifier)/Data")
      entries.append((data.path, name))
      var code: SecStaticCode?
      guard SecStaticCodeCreateWithPath(application as CFURL, [], &code) == errSecSuccess,
        let code else { return entries }
      var information: CFDictionary?
      guard SecCodeCopySigningInformation(code, SecCSFlags(rawValue: kSecCSSigningInformation), &information) == errSecSuccess,
        let values = information as? [String: Any],
        let entitlements = values[kSecCodeInfoEntitlementsDict as String] as? [String: Any],
        let groups = entitlements["com.apple.security.application-groups"] as? [String] else { return entries }
      for group in groups where !group.contains("/") && !group.contains("..") {
        let root = home.appendingPathComponent("Library/Group Containers/\(group)")
        entries.append((root.appendingPathComponent("t").path, name))
        entries.append((root.path, name))
      }
      return entries
    }
    // Read independent bundles in parallel, then merge in path order so
    // shared groups retain the same display name and discovery priority.
    let collected = OSAllocatedUnfairLock(
      initialState: Array(repeating: [(String, String)](), count: apps.count)
    )
    let workers = min(4, apps.count)
    DispatchQueue.concurrentPerform(iterations: workers) { worker in
      for index in stride(from: worker, to: apps.count, by: workers) {
        let entries = locations(apps[index])
        collected.withLock { $0[index] = entries }
      }
    }
    let ordered = collected.withLock { $0 }
    var seen = Set<String>()
    var roots: [[String: String]] = []
    for (path, name) in ordered.joined() where seen.insert(path).inserted {
      roots.append(["path": path, "name": name])
    }
    return ["home": home.path, "roots": roots]
  }
}
