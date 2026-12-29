import Cocoa
import FlutterMacOS

/// The Mac holds only the paired phone's public signing key. App-level
/// approvals never unlock the login session or change system sleep settings.
final class WatchChannel {
  private static weak var current: WatchChannel?
  private var channel: FlutterMethodChannel?
  private var activity: NSObjectProtocol?
  var isActive: Bool { activity != nil }

  static func wake() {
    DispatchQueue.main.async { current?.channel?.invokeMethod("wake", arguments: nil) }
  }

  func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "serlink/watch", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      let args = call.arguments as? [String: Any] ?? [:]
      switch call.method {
      case "qr":
        guard let text = call.arguments as? String, let data = WatchCodec.invitationPNG(text)
        else { result(nil); return }
        result(FlutterStandardTypedData(bytes: data))
      case "verify":
        guard let message = args["message"] as? FlutterStandardTypedData,
          let pub = args["public"] as? FlutterStandardTypedData,
          let proof = args["signature"] as? FlutterStandardTypedData
        else { result(false); return }
        result(WatchCodec.verify(message: message.data, publicKey: pub.data, signature: proof.data))
      case "alerts":
        guard args["enabled"] as? Bool == false, let room = args["room"] as? String
        else { result(false); return }
        CloudKitSyncChannel.removeWatchAlerts(room: room, result: result)
      case "active":
        self?.setActive(call.arguments as? Bool == true)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.channel = channel
    Self.current = self
  }

  private func setActive(_ active: Bool) {
    if active && activity == nil {
      activity = ProcessInfo.processInfo.beginActivity(
        options: [.userInitiated, .idleSystemSleepDisabled],
        reason: "Serlink SSH watch"
      )
    } else if !active, let token = activity {
      ProcessInfo.processInfo.endActivity(token)
      activity = nil
    }
  }

  deinit { setActive(false) }
}
