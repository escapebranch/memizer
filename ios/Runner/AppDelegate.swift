import Flutter
import UIKit
import UniformTypeIdentifiers

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// Kept alive while the folder picker is on screen; UIKit holds its
  /// delegate weakly.
  private var backupFolderPicker: BackupFolderPicker?

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    registerBackupFolderChannel(engineBridge.applicationRegistrar.messenger())

    // The Dart side of this channel is FileSharer (file_sharer.dart).
    // "shareToWhatsApp" is not handled: iOS cannot hand a file to one
    // specific app, and FileSharer never calls it here.
    let share = FlutterMethodChannel(
      name: "memizer/share",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    share.setMethodCallHandler { call, result in
      guard call.method == "copy" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let arguments = call.arguments as? [String: String],
        let path = arguments["path"]
      else {
        result(FlutterError(code: "bad_arguments", message: "path is required", details: nil))
        return
      }
      guard AppDelegate.copyToPasteboard(fileAt: URL(fileURLWithPath: path)) else {
        result(FlutterError(code: "unreadable", message: "Could not read the file", details: nil))
        return
      }
      // false: iOS shows no confirmation of its own, so the app should.
      result(false)
    }
  }

  /// Puts the file's contents on the pasteboard under its own type, so apps
  /// paste it as media. Returns false when the file cannot be read.
  private static func copyToPasteboard(fileAt url: URL) -> Bool {
    guard let data = try? Data(contentsOf: url) else { return false }

    let type = UTType(filenameExtension: url.pathExtension) ?? .data
    UIPasteboard.general.setData(data, forPasteboardType: type.identifier)
    return true
  }
}

// MARK: - Backup folder

/// Lets the user choose a folder once, and writes backups into it from then
/// on — a folder outside the app, so the backup survives an uninstall.
///
/// The Dart side of this channel is BackupFolderAccess
/// (backup_folder_access.dart). A folder's "id" is a base64 security-scoped
/// bookmark, which is what lets the app reach the folder again after a
/// relaunch.
extension AppDelegate {
  fileprivate func registerBackupFolderChannel(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "memizer/backup_folder", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "pick":
        self?.pickBackupFolder(result)
      case "write":
        guard let arguments = call.arguments as? [String: String],
          let folder = arguments["folder"],
          let source = arguments["source"],
          let name = arguments["name"]
        else {
          result(
            FlutterError(
              code: "bad_arguments", message: "folder, source and name are required", details: nil))
          return
        }
        // Copying a whole vault can take a while; it must not block the UI.
        DispatchQueue.global(qos: .utility).async {
          let error = AppDelegate.writeBackup(folderBookmark: folder, source: source, name: name)
          DispatchQueue.main.async { result(error) }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func pickBackupFolder(_ result: @escaping FlutterResult) {
    let window = UIApplication.shared.connectedScenes
      .compactMap { ($0 as? UIWindowScene)?.keyWindow }
      .first
    guard var presenter = window?.rootViewController else {
      result(FlutterError(code: "no_window", message: "Nothing to present from", details: nil))
      return
    }
    while let presented = presenter.presentedViewController { presenter = presented }

    let delegate = BackupFolderPicker { [weak self] outcome in
      self?.backupFolderPicker = nil
      result(outcome)
    }
    backupFolderPicker = delegate

    let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
    picker.delegate = delegate
    presenter.present(picker, animated: true)
  }

  /// Copies the file at `source` into the bookmarked folder as `name`,
  /// replacing the previous backup only once the new one is fully written.
  /// Returns nil on success.
  private static func writeBackup(folderBookmark: String, source: String, name: String)
    -> FlutterError?
  {
    let accessLost = FlutterError(
      code: "access_lost", message: "The backup folder can no longer be reached", details: nil)

    var isStale = false
    guard let bookmark = Data(base64Encoded: folderBookmark),
      let folder = try? URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &isStale),
      folder.startAccessingSecurityScopedResource()
    else { return accessLost }
    defer { folder.stopAccessingSecurityScopedResource() }

    let files = FileManager.default
    let destination = folder.appendingPathComponent(name)
    let incoming = folder.appendingPathComponent(name + ".incoming")
    do {
      try? files.removeItem(at: incoming)
      try files.copyItem(at: URL(fileURLWithPath: source), to: incoming)
      if files.fileExists(atPath: destination.path) {
        _ = try files.replaceItemAt(destination, withItemAt: incoming)
      } else {
        try files.moveItem(at: incoming, to: destination)
      }
      return nil
    } catch {
      try? files.removeItem(at: incoming)
      return FlutterError(code: "write_failed", message: error.localizedDescription, details: nil)
    }
  }
}

/// Receives the folder picker's outcome and turns it into the channel reply:
/// a map with the folder's id and label, or nil when cancelled.
final class BackupFolderPicker: NSObject, UIDocumentPickerDelegate {
  private let completion: (Any?) -> Void

  init(completion: @escaping (Any?) -> Void) {
    self.completion = completion
  }

  func documentPicker(
    _ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]
  ) {
    guard let folder = urls.first else {
      completion(nil)
      return
    }
    let scoped = folder.startAccessingSecurityScopedResource()
    defer { if scoped { folder.stopAccessingSecurityScopedResource() } }

    guard let bookmark = try? folder.bookmarkData() else {
      completion(
        FlutterError(code: "access_lost", message: "Could not remember that folder", details: nil))
      return
    }
    completion(["id": bookmark.base64EncodedString(), "label": folder.lastPathComponent])
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    completion(nil)
  }
}
