import AVFoundation
import CloudKit
import CryptoKit
import Flutter
import LocalAuthentication
import Security
import UIKit
import UserNotifications

final class WatchChannel: NSObject, UNUserNotificationCenterDelegate {
  private static weak var current: WatchChannel?
  private var channel: FlutterMethodChannel?
  private var opening = false
  private var lastOpened: (id: String, date: Date)?
  private var scanning = false
  private var ready = false
  private var viewing = false
  private var cover: UIView?
  private let signing = DispatchQueue(label: "serlink.watch.sign")

  static func wake() {
    DispatchQueue.main.async { current?.channel?.invokeMethod("wake", arguments: nil) }
  }

  // A notification can launch a scene before Flutter creates its engine.
  func prepareForNotifications() {
    Self.current = self
    UNUserNotificationCenter.current().delegate = self
  }

  func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "serlink/watch", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
    self.channel = channel
    NotificationCenter.default.addObserver(self, selector: #selector(conceal(_:)),
      name: UIScene.willDeactivateNotification, object: nil)
  }

  // UIKit may snapshot before Flutter gets a frame to redraw. Keep this
  // cover in the native window until Flutter has rendered the locked route.
  @objc private func conceal(_ note: Notification) {
    guard viewing, cover == nil, let scene = note.object as? UIWindowScene,
      let window = scene.windows.first(where: { $0.isKeyWindow }) else { return }
    let shield = UIView(frame: window.bounds)
    shield.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    shield.backgroundColor = .systemBackground
    let icon = UIImageView(image: UIImage(systemName: "lock.fill"))
    icon.tintColor = .secondaryLabel
    icon.contentMode = .scaleAspectFit
    icon.frame = CGRect(x: 0, y: 0, width: 36, height: 36)
    icon.center = shield.center
    icon.autoresizingMask = [.flexibleLeftMargin, .flexibleRightMargin, .flexibleTopMargin, .flexibleBottomMargin]
    shield.addSubview(icon)
    window.addSubview(shield)
    cover = shield
  }

  private static func failure(_ code: String) -> FlutterError {
    FlutterError(code: code, message: nil, details: nil)
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "viewing":
      viewing = call.arguments as? Bool == true
      if !viewing || UIApplication.shared.applicationState == .active {
        cover?.removeFromSuperview()
        cover = nil
      }
      result(nil)
    case "ready":
      ready = true
      result(opening)
      opening = false
    case "scan":
      guard !scanning, SecureEnclave.isAvailable,
        LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
      else { result(Self.failure("biometry")); return }
      scanning = true
      AVCaptureDevice.requestAccess(for: .video) { [weak self] allowed in
        DispatchQueue.main.async {
          guard allowed, let presenter = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .filter({ $0.activationState == .foregroundActive })
            .flatMap({ $0.windows }).first(where: { $0.isKeyWindow })?.rootViewController,
            presenter.presentedViewController == nil
          else {
            self?.scanning = false
            result(Self.failure("camera"))
            return
          }
          let scanner = WatchScanner()
          scanner.title = args["title"] as? String
          scanner.completion = { value in
            self?.scanning = false
            result(value)
          }
          let navigation = UINavigationController(rootViewController: scanner)
          navigation.modalPresentationStyle = .fullScreen
          presenter.present(navigation, animated: true)
        }
      }
    case "generate":
      signing.async {
        guard SecureEnclave.isAvailable,
          let acl = SecAccessControlCreateWithFlags(
            nil, kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            [.privateKeyUsage, .biometryCurrentSet], nil),
          let key = try? SecureEnclave.P256.Signing.PrivateKey(accessControl: acl)
        else {
          DispatchQueue.main.async { result(Self.failure("biometry")) }
          return
        }
        // dataRepresentation is a device-bound, opaque enclave handle.
        let publicKey = key.publicKey.x963Representation
        let handle = key.dataRepresentation
        DispatchQueue.main.async {
          result(["public": FlutterStandardTypedData(bytes: publicKey),
                  "handle": FlutterStandardTypedData(bytes: handle)])
        }
      }
    case "sign":
      guard let handle = args["handle"] as? FlutterStandardTypedData,
        let message = args["message"] as? FlutterStandardTypedData,
        message.data.count <= 16384, handle.data.count <= 2048,
        let reason = args["reason"] as? String, !reason.isEmpty
      else { result(Self.failure("biometry")); return }
      signing.async {
        // Never reuse the context that unlocked the viewing key. Every
        // action requires use of the protected per-pair private key.
        let context = LAContext()
        context.localizedReason = reason
        context.localizedFallbackTitle = ""
        context.touchIDAuthenticationAllowableReuseDuration = 0
        defer { context.invalidate() }
        guard let key = try? SecureEnclave.P256.Signing.PrivateKey(
            dataRepresentation: handle.data, authenticationContext: context),
          let signature = try? key.signature(for: message.data).rawRepresentation
        else {
          DispatchQueue.main.async { result(Self.failure("biometry")) }
          return
        }
        DispatchQueue.main.async { result(FlutterStandardTypedData(bytes: signature)) }
      }
    case "openNotificationSettings":
      let address: String
      if #available(iOS 16.0, *) {
        address = UIApplication.openNotificationSettingsURLString
      } else {
        address = UIApplication.openSettingsURLString
      }
      guard let url = URL(string: address) else { result(false); return }
      UIApplication.shared.open(url, options: [:]) { opened in result(opened) }
    case "alerts", "alertStatus":
      alerts(args, lookup: call.method == "alertStatus", result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func alerts(_ args: [String: Any], lookup: Bool, result: @escaping FlutterResult) {
    #if targetEnvironment(simulator)
    if lookup { result("off") } else { result(false) }
    #else
    guard let room = args["room"] as? String,
      room.range(of: "^[a-zA-Z0-9_-]{32}$", options: .regularExpression) != nil
    else { result(false); return }
    let identifier = "serlink-watch-" + room
    let database = CKContainer(identifier: "iCloud.com.alkinum.serlink").privateCloudDatabase
    if lookup {
      database.fetch(withSubscriptionID: identifier) { subscription, error in
        if let error, (error as? CKError)?.code != .unknownItem {
          DispatchQueue.main.async { result(Self.failure("alerts")) }
          return
        }
        UNUserNotificationCenter.current().getNotificationSettings { settings in
          let enabled = settings.authorizationStatus == .authorized && settings.alertSetting == .enabled
          let blocked = settings.authorizationStatus == .denied ||
            (settings.authorizationStatus == .authorized && !enabled)
          let status = subscription == nil ? (blocked ? "blocked" : "off") : (enabled ? "on" : "muted")
          DispatchQueue.main.async { result(status) }
        }
      }
      return
    }
    if args["enabled"] as? Bool != true {
      let center = UNUserNotificationCenter.current()
      center.getDeliveredNotifications { notifications in
        let delivered = notifications.compactMap { notification in
          Self.alertID(notification) == identifier ? notification.request.identifier : nil
        }
        center.removeDeliveredNotifications(withIdentifiers: delivered)
      }
      database.delete(withSubscriptionID: identifier) { _, error in
        DispatchQueue.main.async { result(error == nil || (error as? CKError)?.code == .unknownItem) }
      }
      return
    }
    guard let body = args["body"] as? String, !body.isEmpty else { result(false); return }
    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { yes, _ in
      guard yes else { DispatchQueue.main.async { result(false) }; return }
      let subscription = CKQuerySubscription(
        recordType: "SerlinkSyncObject",
        predicate: NSPredicate(format: "path == %@", "watch/\(room)/2"),
        subscriptionID: identifier,
        options: [.firesOnRecordCreation, .firesOnRecordUpdate])
      let notification = CKSubscription.NotificationInfo()
      notification.alertBody = body
      notification.soundName = "default"
      notification.shouldSendContentAvailable = true
      subscription.notificationInfo = notification
      let operation = CKModifySubscriptionsOperation(
        subscriptionsToSave: [subscription], subscriptionIDsToDelete: nil)
      operation.modifySubscriptionsResultBlock = { outcome in
        DispatchQueue.main.async {
          if case .success = outcome { result(true) } else { result(false) }
        }
      }
      database.add(operation)
    }
    #endif
  }

  private static func alertID(_ notification: UNNotification) -> String? {
    guard notification.request.trigger is UNPushNotificationTrigger,
      let identifier = CKNotification(
        fromRemoteNotificationDictionary: notification.request.content.userInfo)?.subscriptionID,
      identifier.range(of: "^serlink-watch-[a-zA-Z0-9_-]{32}$", options: .regularExpression) != nil
    else { return nil }
    return identifier
  }

  // The scene and notification delegates may receive the same cold launch.
  // Only navigate. No payload, approval or URL crosses the channel.
  static func open(_ response: UNNotificationResponse) {
    guard response.actionIdentifier == UNNotificationDefaultActionIdentifier,
      alertID(response.notification) != nil else { return }
    let event = (id: response.notification.request.identifier, date: response.notification.date)
    DispatchQueue.main.async {
      guard let target = current else { return }
      if let previous = target.lastOpened, previous == event { return }
      target.lastOpened = event
      if target.ready { target.channel?.invokeMethod("open", arguments: nil) }
      else { target.opening = true }
    }
  }

  func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
    if Self.alertID(notification) != nil {
      Self.wake()
      completionHandler([.banner, .sound])
    } else {
      completionHandler([])
    }
  }

  func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void) {
    Self.open(response)
    completionHandler()
  }
}

private final class WatchScanner: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
  var completion: FlutterResult?
  private let capture = AVCaptureSession()
  private let queue = DispatchQueue(label: "serlink.watch.camera")
  private var preview: AVCaptureVideoPreviewLayer?

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .black
    navigationItem.leftBarButtonItem = UIBarButtonItem(
      barButtonSystemItem: .cancel, target: self, action: #selector(cancel))
    let code = AVCaptureMetadataOutput()
    guard let camera = AVCaptureDevice.default(for: .video),
      let input = try? AVCaptureDeviceInput(device: camera),
      capture.canAddInput(input) else { unavailable(); return }
    capture.addInput(input)
    guard capture.canAddOutput(code) else { unavailable(); return }
    capture.addOutput(code)
    guard code.availableMetadataObjectTypes.contains(.qr) else { unavailable(); return }
    code.setMetadataObjectsDelegate(self, queue: .main)
    code.metadataObjectTypes = [.qr]
    NotificationCenter.default.addObserver(
      self, selector: #selector(backgrounded(_:)),
      name: UIApplication.didEnterBackgroundNotification, object: nil)
    let preview = AVCaptureVideoPreviewLayer(session: capture)
    preview.videoGravity = .resizeAspectFill
    view.layer.addSublayer(preview)
    self.preview = preview
    let capture = self.capture
    queue.async { capture.startRunning() }
  }

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    preview?.frame = view.bounds
  }

  private func unavailable() {
    DispatchQueue.main.async {
      self.finish(FlutterError(code: "camera", message: nil, details: nil))
    }
  }

  @objc private func backgrounded(_ notification: Notification) { finish(nil) }
  @objc private func cancel() { finish(nil) }

  func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput objects: [AVMetadataObject],
    from connection: AVCaptureConnection) {
    for object in objects {
      if let code = (object as? AVMetadataMachineReadableCodeObject)?.stringValue,
        code.hasPrefix("serlink-watch:1:"), code.utf8.count <= 1400 {
        finish(code)
        return
      }
    }
  }

  private func finish(_ value: Any?) {
    guard let result = completion else { return }
    completion = nil
    let capture = self.capture
    queue.async { capture.stopRunning() }
    dismiss(animated: UIApplication.shared.applicationState == .active) { result(value) }
  }
}
