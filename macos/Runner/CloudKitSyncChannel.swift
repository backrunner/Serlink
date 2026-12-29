import AppKit
import CloudKit
import FlutterMacOS
import Foundation
import Security

/// Bridges the `serlink/cloudkit` method channel to the user's private CloudKit
/// database. Each remote object is a `SerlinkSyncObject` record whose
/// `recordName` encodes the object path; payloads are opaque encrypted bytes.
class CloudKitSyncChannel: NSObject, FlutterStreamHandler {
  static let channelName = "serlink/cloudkit"
  static let eventsChannelName = "serlink/cloudkit/events"

  private static let recordType = "SerlinkSyncObject"
  private static let pathField = "path"
  private static let dataField = "data"
  private static let containerIdentifier = "iCloud.com.alkinum.serlink"
  private static let subscriptionID = "serlink-sync-objects"
  private static let maxBatchRecords = 200

  private static weak var activeChannel: CloudKitSyncChannel?
  private static var hasPendingRemoteChange = false
  private static let timestampFormatter = ISO8601DateFormatter()

  private lazy var container = CKContainer(identifier: Self.containerIdentifier)
  private lazy var database = container.privateCloudDatabase
  private var channel: FlutterMethodChannel?
  private var eventChannel: FlutterEventChannel?
  private var eventSink: FlutterEventSink?
  private var subscriptionRequested = false

  func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: Self.channelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
    let eventChannel = FlutterEventChannel(name: Self.eventsChannelName, binaryMessenger: messenger)
    eventChannel.setStreamHandler(self)
    self.channel = channel
    self.eventChannel = eventChannel
    Self.activeChannel = self
    Self.registerForRemoteNotifications()
    ensureRemoteChangeSubscription()
    flushPendingRemoteChanges()
  }

  func onListen(
    withArguments arguments: Any?,
    eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    eventSink = events
    Self.registerForRemoteNotifications()
    ensureRemoteChangeSubscription()
    flushPendingRemoteChanges()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    eventSink = nil
    return nil
  }

  // Watch mailboxes are independent from the vault manifest. A heartbeat
  // must not pull a vault snapshot or trigger an automatic sync.
  private static func routeWatch(_ notification: CKNotification) -> Bool {
    guard notification.subscriptionID?.hasPrefix("serlink-watch-") == true ||
      (notification as? CKQueryNotification)?.recordID?.recordName.hasPrefix("d2F0Y2gv") == true
    else { return false }
    WatchChannel.wake()
    return true
  }

  @discardableResult
  func handleRemoteNotification(_ userInfo: [String: Any]) -> Bool {
    guard let notification = CKNotification(fromRemoteNotificationDictionary: userInfo) else { return false }
    if Self.routeWatch(notification) { return true }
    guard notification.subscriptionID == Self.subscriptionID
    else {
      return false
    }
    emitRemoteChange(source: "push")
    return true
  }

  @discardableResult
  static func handleRemoteNotification(_ userInfo: [String: Any]) -> Bool {
    guard let notification = CKNotification(fromRemoteNotificationDictionary: userInfo) else { return false }
    if routeWatch(notification) { return true }
    guard notification.subscriptionID == subscriptionID
    else {
      return false
    }
    DispatchQueue.main.async {
      if let channel = activeChannel {
        channel.emitRemoteChange(source: "push")
      } else {
        hasPendingRemoteChange = true
      }
    }
    return true
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let arguments = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "isAvailable":
      isAvailable(result: result)
    case "readObject":
      guard let path = arguments["path"] as? String else {
        result(Self.argumentError("path"))
        return
      }
      readObject(path: path, result: result)
    case "readObjects":
      guard let paths = arguments["paths"] as? [String] else {
        result(Self.argumentError("paths"))
        return
      }
      readObjects(paths: paths, result: result)
    case "writeObject":
      guard let path = arguments["path"] as? String,
        let data = (arguments["data"] as? FlutterStandardTypedData)?.data
      else {
        result(Self.argumentError("path/data"))
        return
      }
      writeObject(path: path, data: data, result: result)
    case "writeObjects":
      guard let rawObjects = arguments["objects"] as? [String: FlutterStandardTypedData] else {
        result(Self.argumentError("objects"))
        return
      }
      writeObjects(rawObjects: rawObjects, result: result)
    case "writeObjectIfUnchanged":
      guard let path = arguments["path"] as? String,
        let data = (arguments["data"] as? FlutterStandardTypedData)?.data
      else {
        result(Self.argumentError("path/data"))
        return
      }
      let expectedData = (arguments["expectedData"] as? FlutterStandardTypedData)?.data
      writeObjectIfUnchanged(path: path, data: data, expectedData: expectedData, result: result)
    case "deleteObject":
      guard let path = arguments["path"] as? String else {
        result(Self.argumentError("path"))
        return
      }
      deleteObject(path: path, result: result)
    case "deleteObjects":
      guard let paths = arguments["paths"] as? [String] else {
        result(Self.argumentError("paths"))
        return
      }
      deleteObjects(paths: paths, result: result)
    case "listObjects":
      listObjects(prefix: arguments["prefix"] as? String, result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func isAvailable(result: @escaping FlutterResult) {
    guard Self.hasCloudKitEntitlements else {
      result(false)
      return
    }
    container.accountStatus { status, error in
      if let error = error {
        Self.complete(result, Self.flutterError(error))
        return
      }
      Self.complete(result, status == .available)
    }
  }

  private func readObject(path: String, result: @escaping FlutterResult) {
    guard Self.hasCloudKitEntitlements else {
      result(Self.unavailableError())
      return
    }
    database.fetch(withRecordID: recordID(for: path)) { record, error in
      if let error = error, Self.isNotFound(error) {
        Self.complete(result, nil)
        return
      }
      if let error = error {
        Self.complete(result, Self.flutterError(error))
        return
      }
      guard let data = Self.assetData(from: record) else {
        Self.complete(result, nil)
        return
      }
      Self.complete(result, FlutterStandardTypedData(bytes: data))
    }
  }

  private func readObjects(paths: [String], result: @escaping FlutterResult) {
    guard Self.hasCloudKitEntitlements else {
      result(Self.unavailableError())
      return
    }
    var uniquePaths: [String] = []
    var seenPaths = Set<String>()
    for path in paths where seenPaths.insert(path).inserted {
      uniquePaths.append(path)
    }
    if uniquePaths.isEmpty {
      Self.complete(result, [String: FlutterStandardTypedData]())
      return
    }

    let chunks = Self.chunked(uniquePaths, size: Self.maxBatchRecords)
    var collected: [String: FlutterStandardTypedData] = [:]
    let lock = NSLock()

    func fetchChunk(at index: Int) {
      if index >= chunks.count {
        lock.lock()
        let snapshot = collected
        lock.unlock()
        Self.complete(result, snapshot)
        return
      }

      let chunk = chunks[index]
      var pathByID: [CKRecord.ID: String] = [:]
      var recordIDs: [CKRecord.ID] = []
      recordIDs.reserveCapacity(chunk.count)
      for path in chunk {
        let id = recordID(for: path)
        pathByID[id] = path
        recordIDs.append(id)
      }

      var chunkError: Error?
      let operation = CKFetchRecordsOperation(recordIDs: recordIDs)
      operation.qualityOfService = .userInitiated
      operation.perRecordResultBlock = { recordID, recordResult in
        switch recordResult {
        case .success(let record):
          guard let path = pathByID[recordID],
            let data = Self.assetData(from: record)
          else {
            return
          }
          let typed = FlutterStandardTypedData(bytes: data)
          lock.lock()
          collected[path] = typed
          lock.unlock()
        case .failure(let error):
          if Self.isNotFound(error) {
            return
          }
          lock.lock()
          if chunkError == nil {
            chunkError = error
          }
          lock.unlock()
        }
      }
      operation.fetchRecordsResultBlock = { operationResult in
        lock.lock()
        let recordedError = chunkError
        lock.unlock()
        if let error = recordedError {
          Self.complete(result, Self.flutterError(error))
          return
        }
        switch operationResult {
        case .success:
          fetchChunk(at: index + 1)
        case .failure(let error):
          if let realError = Self.firstNonMissingError(error) {
            Self.complete(result, Self.flutterError(realError))
          } else {
            fetchChunk(at: index + 1)
          }
        }
      }
      database.add(operation)
    }

    fetchChunk(at: 0)
  }

  private func writeObject(path: String, data: Data, result: @escaping FlutterResult) {
    guard Self.hasCloudKitEntitlements else {
      result(Self.unavailableError())
      return
    }
    let record = CKRecord(recordType: Self.recordType, recordID: recordID(for: path))
    saveObject(path: path, data: data, record: record, savePolicy: .allKeys, result: result)
  }

  private func writeObjects(
    rawObjects: [String: FlutterStandardTypedData],
    result: @escaping FlutterResult
  ) {
    guard Self.hasCloudKitEntitlements else {
      result(Self.unavailableError())
      return
    }
    if rawObjects.isEmpty {
      Self.complete(result, nil)
      return
    }
    let entries = Array(rawObjects)
    let chunks = Self.chunked(entries, size: Self.maxBatchRecords)

    func saveChunk(at index: Int) {
      if index >= chunks.count {
        Self.complete(result, nil)
        return
      }
      let chunk = chunks[index]
      var records: [CKRecord] = []
      var fileURLs: [URL] = []
      records.reserveCapacity(chunk.count)
      fileURLs.reserveCapacity(chunk.count)

      do {
        for (path, typedData) in chunk {
          let fileURL = try Self.temporaryFile(for: typedData.data)
          fileURLs.append(fileURL)
          let record = CKRecord(recordType: Self.recordType, recordID: recordID(for: path))
          record[Self.pathField] = path as CKRecordValue
          record[Self.dataField] = CKAsset(fileURL: fileURL)
          records.append(record)
        }
      } catch {
        for url in fileURLs {
          try? FileManager.default.removeItem(at: url)
        }
        Self.complete(result, Self.flutterError(error))
        return
      }

      let operation = CKModifyRecordsOperation(recordsToSave: records, recordIDsToDelete: nil)
      operation.savePolicy = .allKeys
      operation.qualityOfService = .userInitiated
      operation.modifyRecordsResultBlock = { saveResult in
        for url in fileURLs {
          try? FileManager.default.removeItem(at: url)
        }
        switch saveResult {
        case .success:
          saveChunk(at: index + 1)
        case .failure(let error):
          Self.complete(result, Self.flutterError(error))
        }
      }
      database.add(operation)
    }

    saveChunk(at: 0)
  }

  private func writeObjectIfUnchanged(
    path: String,
    data: Data,
    expectedData: Data?,
    result: @escaping FlutterResult
  ) {
    guard Self.hasCloudKitEntitlements else {
      result(Self.unavailableError())
      return
    }
    let recordID = recordID(for: path)
    database.fetch(withRecordID: recordID) { [weak self] record, error in
      guard let self else {
        Self.complete(result, Self.unavailableError())
        return
      }
      if let error = error, Self.isNotFound(error) {
        guard expectedData == nil else {
          Self.complete(result, Self.conflictError())
          return
        }
        let newRecord = CKRecord(recordType: Self.recordType, recordID: recordID)
        self.saveObject(path: path, data: data, record: newRecord, savePolicy: .ifServerRecordUnchanged, result: result)
        return
      }
      if let error = error {
        Self.complete(result, Self.flutterError(error))
        return
      }
      guard let record = record else {
        Self.complete(result, Self.conflictError())
        return
      }
      guard let expectedData = expectedData,
        let currentData = Self.assetData(from: record),
        currentData == expectedData
      else {
        Self.complete(result, Self.conflictError())
        return
      }
      self.saveObject(path: path, data: data, record: record, savePolicy: .ifServerRecordUnchanged, result: result)
    }
  }

  private func saveObject(
    path: String,
    data: Data,
    record: CKRecord,
    savePolicy: CKModifyRecordsOperation.RecordSavePolicy,
    result: @escaping FlutterResult
  ) {
    let fileURL: URL
    do {
      fileURL = try Self.temporaryFile(for: data)
    } catch {
      Self.complete(result, Self.flutterError(error))
      return
    }
    record[Self.pathField] = path as CKRecordValue
    record[Self.dataField] = CKAsset(fileURL: fileURL)
    let operation = CKModifyRecordsOperation(recordsToSave: [record], recordIDsToDelete: nil)
    operation.savePolicy = savePolicy
    operation.modifyRecordsResultBlock = { saveResult in
      try? FileManager.default.removeItem(at: fileURL)
      switch saveResult {
      case .success:
        Self.complete(result, nil)
      case .failure(let error):
        Self.complete(result, Self.flutterError(error))
      }
    }
    database.add(operation)
  }

  private func deleteObject(path: String, result: @escaping FlutterResult) {
    guard Self.hasCloudKitEntitlements else {
      result(Self.unavailableError())
      return
    }
    database.delete(withRecordID: recordID(for: path)) { _, error in
      if let error = error, Self.isNotFound(error) {
        Self.complete(result, nil)
        return
      }
      if let error = error {
        Self.complete(result, Self.flutterError(error))
        return
      }
      Self.complete(result, nil)
    }
  }

  private func deleteObjects(paths: [String], result: @escaping FlutterResult) {
    guard Self.hasCloudKitEntitlements else {
      result(Self.unavailableError())
      return
    }
    var uniqueIDs: [CKRecord.ID] = []
    var seenPaths = Set<String>()
    for path in paths where seenPaths.insert(path).inserted {
      uniqueIDs.append(recordID(for: path))
    }
    if uniqueIDs.isEmpty {
      Self.complete(result, nil)
      return
    }

    let chunks = Self.chunked(uniqueIDs, size: Self.maxBatchRecords)
    func deleteChunk(at index: Int) {
      if index >= chunks.count {
        Self.complete(result, nil)
        return
      }
      let operation = CKModifyRecordsOperation(
        recordsToSave: nil,
        recordIDsToDelete: chunks[index]
      )
      operation.qualityOfService = .userInitiated
      operation.modifyRecordsResultBlock = { deleteResult in
        switch deleteResult {
        case .success:
          deleteChunk(at: index + 1)
        case .failure(let error):
          if let realError = Self.firstNonMissingError(error) {
            Self.complete(result, Self.flutterError(realError))
          } else {
            deleteChunk(at: index + 1)
          }
        }
      }
      database.add(operation)
    }

    deleteChunk(at: 0)
  }

  private func listObjects(prefix: String?, result: @escaping FlutterResult) {
    guard Self.hasCloudKitEntitlements else {
      result(Self.unavailableError())
      return
    }
    let query = CKQuery(recordType: Self.recordType, predicate: NSPredicate(value: true))
    var paths: [String] = []
    var recordError: Error?
    var completed = false
    let lock = NSLock()

    func appendPath(_ path: String) {
      lock.lock()
      defer { lock.unlock() }
      paths.append(path)
    }

    func setRecordError(_ error: Error) {
      lock.lock()
      defer { lock.unlock() }
      if recordError == nil {
        recordError = error
      }
    }

    func snapshot() -> (paths: [String], error: Error?) {
      lock.lock()
      defer { lock.unlock() }
      return (paths, recordError)
    }

    func completeOnce(_ value: Any?) {
      lock.lock()
      defer { lock.unlock() }
      if completed {
        return
      }
      completed = true
      Self.complete(result, value)
    }

    func addOperation(_ operation: CKQueryOperation) {
      operation.desiredKeys = [Self.pathField]
      operation.recordMatchedBlock = { _, recordResult in
        switch recordResult {
        case .success(let record):
          guard let path = record[Self.pathField] as? String else {
            return
          }
          if let prefix, !path.hasPrefix(prefix) {
            return
          }
          appendPath(path)
        case .failure(let error):
          setRecordError(error)
        }
      }
      operation.queryResultBlock = { queryResult in
        switch queryResult {
        case .success(let cursor):
          if let error = snapshot().error {
            if Self.isNotFound(error) {
              completeOnce([String]())
            } else {
              completeOnce(Self.flutterError(error))
            }
            return
          }
          if let cursor = cursor {
            addOperation(CKQueryOperation(cursor: cursor))
          } else {
            completeOnce(snapshot().paths)
          }
        case .failure(let error):
          if Self.isNotFound(error) {
            completeOnce([String]())
          } else {
            completeOnce(Self.flutterError(error))
          }
        }
      }
      database.add(operation)
    }

    addOperation(CKQueryOperation(query: query))
  }

  private func ensureRemoteChangeSubscription() {
    guard Self.hasCloudKitEntitlements else {
      return
    }
    if subscriptionRequested {
      return
    }
    subscriptionRequested = true
    saveRemoteChangeSubscription()
  }

  private func saveRemoteChangeSubscription() {
    let options: CKQuerySubscription.Options = [
      .firesOnRecordCreation,
      .firesOnRecordUpdate,
      .firesOnRecordDeletion,
    ]
    let subscription = CKQuerySubscription(
      recordType: Self.recordType,
      predicate: NSPredicate(value: true),
      subscriptionID: Self.subscriptionID,
      options: options
    )
    let notificationInfo = CKSubscription.NotificationInfo()
    notificationInfo.shouldSendContentAvailable = true
    subscription.notificationInfo = notificationInfo
    let operation = CKModifySubscriptionsOperation(
      subscriptionsToSave: [subscription],
      subscriptionIDsToDelete: nil
    )
    operation.modifySubscriptionsResultBlock = { [weak self] result in
      if case .failure = result {
        DispatchQueue.main.async {
          self?.subscriptionRequested = false
        }
      }
    }
    database.add(operation)
  }

  private func emitRemoteChange(source: String) {
    DispatchQueue.main.async {
      guard let eventSink = self.eventSink else {
        Self.hasPendingRemoteChange = true
        return
      }
      eventSink(Self.remoteChangeEvent(source: source))
    }
  }

  private func flushPendingRemoteChanges() {
    DispatchQueue.main.async {
      guard Self.hasPendingRemoteChange, let eventSink = self.eventSink else {
        return
      }
      Self.hasPendingRemoteChange = false
      eventSink(Self.remoteChangeEvent(source: "pending"))
    }
  }

  private func recordID(for path: String) -> CKRecord.ID {
    let encoded =
      path.data(using: .utf8)?.base64EncodedString()
      .replacingOccurrences(of: "/", with: "_")
      .replacingOccurrences(of: "+", with: "-")
      .replacingOccurrences(of: "=", with: "") ?? path
    return CKRecord.ID(recordName: encoded)
  }

  private static func assetData(from record: CKRecord?) -> Data? {
    guard let asset = record?[dataField] as? CKAsset,
      let fileURL = asset.fileURL
    else {
      return nil
    }
    return try? Data(contentsOf: fileURL)
  }

  private static func temporaryFile(for data: Data) throws -> URL {
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString)
    try data.write(to: url, options: .atomic)
    return url
  }

  static func removeWatchAlerts(room: String, result: @escaping FlutterResult) {
    guard hasCloudKitEntitlements,
      room.range(of: "^[a-zA-Z0-9_-]{32}$", options: .regularExpression) != nil
    else { result(false); return }
    let db = CKContainer(identifier: containerIdentifier).privateCloudDatabase
    db.delete(withSubscriptionID: "serlink-watch-" + room) { _, error in
      DispatchQueue.main.async { result(error == nil || (error as? CKError)?.code == .unknownItem) }
    }
  }

  private static var hasCloudKitEntitlements: Bool {
    entitlementValues("com.apple.developer.icloud-services").contains("CloudKit")
      && entitlementValues("com.apple.developer.icloud-container-identifiers")
        .contains(containerIdentifier)
  }

  private static var hasPushEntitlement: Bool {
    entitlementValues("com.apple.developer.aps-environment").isEmpty == false
  }

  private static func entitlementValues(_ name: String) -> [String] {
    guard let task = SecTaskCreateFromSelf(nil),
      let value = SecTaskCopyValueForEntitlement(task, name as CFString, nil)
    else {
      return []
    }
    if let values = value as? [String] {
      return values
    }
    if let value = value as? String {
      return [value]
    }
    return []
  }

  private static func registerForRemoteNotifications() {
    guard hasPushEntitlement else {
      return
    }
    DispatchQueue.main.async {
      NSApplication.shared.registerForRemoteNotifications()
    }
  }

  private static func argumentError(_ name: String) -> FlutterError {
    FlutterError(
      code: "sync.cloudkit.invalid_arguments",
      message: "Missing required argument: \(name).",
      details: nil
    )
  }

  private static func conflictError() -> FlutterError {
    FlutterError(
      code: "sync.provider.conflict",
      message: "Remote sync data changed while syncing.",
      details: nil
    )
  }

  private static func unavailableError() -> FlutterError {
    FlutterError(
      code: "sync.cloudkit.unavailable",
      message: "iCloud sync requires a signed app with CloudKit entitlements.",
      details: nil
    )
  }

  private static func complete(_ result: @escaping FlutterResult, _ value: Any?) {
    DispatchQueue.main.async {
      result(value)
    }
  }

  private static func remoteChangeEvent(source: String) -> [String: Any] {
    [
      "type": "remoteChange",
      "source": source,
      "receivedAt": timestampFormatter.string(from: Date()),
    ]
  }

  private static func flutterError(_ error: Error) -> FlutterError {
    if isConflict(error) {
      return conflictError()
    }
    if let ckError = error as? CKError {
      switch ckError.code {
      case .notAuthenticated:
        return FlutterError(
          code: "sync.cloudkit.not_authenticated",
          message: "Sign in to iCloud to enable sync.",
          details: error.localizedDescription
        )
      case .permissionFailure, .badContainer:
        return FlutterError(
          code: "sync.cloudkit.unavailable",
          message: "iCloud sync requires a signed app with CloudKit entitlements.",
          details: error.localizedDescription
        )
      case .networkUnavailable, .networkFailure:
        return FlutterError(
          code: "sync.cloudkit.network_unavailable",
          message: error.localizedDescription,
          details: nil
        )
      case .serviceUnavailable, .requestRateLimited, .zoneBusy, .accountTemporarilyUnavailable:
        return FlutterError(
          code: "sync.cloudkit.temporarily_unavailable",
          message: error.localizedDescription,
          details: nil
        )
      default:
        break
      }
    }
    return FlutterError(
      code: "sync.cloudkit.failed",
      message: error.localizedDescription,
      details: nil
    )
  }

  private static func isNotFound(_ error: Error) -> Bool {
    guard let ckError = error as? CKError else {
      return false
    }
    return ckError.code == .unknownItem || ckError.code == .zoneNotFound
  }

  private static func firstNonMissingError(_ error: Error) -> Error? {
    if isNotFound(error) {
      return nil
    }
    if let ckError = error as? CKError, ckError.code == .partialFailure,
      let partialErrors = ckError.partialErrorsByItemID
    {
      for itemError in partialErrors.values {
        if let realError = firstNonMissingError(itemError) {
          return realError
        }
      }
      return nil
    }
    return error
  }

  private static func chunked<T>(_ items: [T], size: Int) -> [[T]] {
    guard size > 0, !items.isEmpty else {
      return []
    }
    var chunks: [[T]] = []
    chunks.reserveCapacity((items.count + size - 1) / size)
    var index = 0
    while index < items.count {
      let end = min(index + size, items.count)
      chunks.append(Array(items[index..<end]))
      index = end
    }
    return chunks
  }

  private static func isConflict(_ error: Error) -> Bool {
    guard let ckError = error as? CKError else {
      return false
    }
    if ckError.code == .serverRecordChanged {
      return true
    }
    if let partialErrors = ckError.partialErrorsByItemID {
      return partialErrors.values.contains { isConflict($0) }
    }
    return false
  }
}
