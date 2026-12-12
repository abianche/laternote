import Flutter
import UIKit
import UniformTypeIdentifiers

/// The backup folder: picked in Files (including iCloud Drive and other
/// file providers), kept as a bookmark so access survives restarts and
/// reboots, and written with file coordination so providers see changes.
final class BackupFolder: NSObject, FlutterPlugin, BackupFolderHostApi,
  UIDocumentPickerDelegate
{
  /// Only touched on the main thread.
  private var pending: CheckedContinuation<URL?, Error>?

  static func register(with registrar: FlutterPluginRegistrar) {
    BackupFolderHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: BackupFolder())
  }

  func pickFolder() async throws -> PickedFolder? {
    let picked: URL? = try await withCheckedThrowingContinuation { continuation in
      DispatchQueue.main.async { self.present(continuation) }
    }
    guard let url = picked else { return nil }
    return try guarded {
      guard url.startAccessingSecurityScopedResource() else { throw failure("permission_lost") }
      defer { url.stopAccessingSecurityScopedResource() }
      let name =
        (try? url.resourceValues(forKeys: [.localizedNameKey]).localizedName)
        ?? url.lastPathComponent
      return PickedFolder(access: try bookmark(url), name: name)
    }
  }

  /// A bookmark holds no lasting grant on iOS, so forgetting it is enough.
  func releaseFolder(access: String) throws {}

  func readFile(access: String, name: String, maxBytes: Int64) throws -> FlutterStandardTypedData? {
    var content: Data?
    _ = try inFolder(access) { folder in
      var coordinationError: NSError?
      var readError: Error?
      // Coordinating first makes iCloud Drive download a file it keeps online.
      NSFileCoordinator().coordinate(
        readingItemAt: folder.appendingPathComponent(name), options: [], error: &coordinationError
      ) { file in
        do {
          let size = try file.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
          guard Int64(size) <= maxBytes else { throw failure("too_large") }
          content = try Data(contentsOf: file)
        } catch {
          readError = error
        }
      }
      if let error = coordinationError ?? readError {
        // The folder was just reached, so only the file isn't there.
        if (error as? BackupFolderError) == nil, code(for: error as NSError) == "folder_missing" {
          return
        }
        throw error
      }
    }
    return content.map { FlutterStandardTypedData(bytes: $0) }
  }

  func writeFile(access: String, name: String, bytes: FlutterStandardTypedData) throws -> String? {
    try inFolder(access) { folder in
      try coordinate(writing: folder.appendingPathComponent(name), options: .forReplacing) {
        try bytes.data.write(to: $0)
      }
    }
  }

  func replaceFile(access: String, from: String, to: String) throws {
    _ = try inFolder(access) { folder in
      let source = folder.appendingPathComponent(from)
      let target = folder.appendingPathComponent(to)
      var coordinationError: NSError?
      var moveError: Error?
      NSFileCoordinator().coordinate(
        writingItemAt: source, options: .forMoving, writingItemAt: target,
        options: .forReplacing, error: &coordinationError
      ) { source, target in
        do {
          if FileManager.default.fileExists(atPath: target.path) {
            // Atomic: the old file stays until the new one takes its place.
            _ = try FileManager.default.replaceItemAt(target, withItemAt: source)
          } else {
            try FileManager.default.moveItem(at: source, to: target)
          }
        } catch {
          moveError = error
        }
      }
      if let error = coordinationError ?? moveError { throw error }
    }
  }

  func deleteFile(access: String, name: String) throws {
    _ = try inFolder(access) { folder in
      let file = folder.appendingPathComponent(name)
      try coordinate(writing: file, options: .forDeleting) {
        if FileManager.default.fileExists(atPath: $0.path) {
          try FileManager.default.removeItem(at: $0)
        }
      }
    }
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL])
  {
    pending?.resume(returning: urls.first)
    pending = nil
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    pending?.resume(returning: nil)
    pending = nil
  }

  private func present(_ continuation: CheckedContinuation<URL?, Error>) {
    guard pending == nil, let presenter = topViewController() else {
      continuation.resume(throwing: failure("write_failed"))
      return
    }
    pending = continuation
    let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
    picker.delegate = self
    presenter.present(picker, animated: true)
  }

  private func topViewController() -> UIViewController? {
    let scene = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .first { $0.activationState == .foregroundActive }
    var top = scene?.keyWindow?.rootViewController
    while let presented = top?.presentedViewController { top = presented }
    return top
  }

  /// Resolves [access], keeps access while [body] runs and returns a fresh
  /// bookmark when the old one went stale.
  private func inFolder(_ access: String, _ body: (URL) throws -> Void) throws -> String? {
    try guarded {
      guard let data = Data(base64Encoded: access) else { throw failure("folder_missing") }
      var stale = false
      let folder: URL
      do {
        folder = try URL(
          resolvingBookmarkData: data, options: [], relativeTo: nil, bookmarkDataIsStale: &stale)
      } catch {
        throw failure("folder_missing")
      }
      guard folder.startAccessingSecurityScopedResource() else {
        throw failure("permission_lost")
      }
      defer { folder.stopAccessingSecurityScopedResource() }
      guard (try? folder.checkResourceIsReachable()) == true else {
        throw failure("folder_missing")
      }
      try body(folder)
      return stale ? (try? bookmark(folder)) : nil
    }
  }

  private func bookmark(_ url: URL) throws -> String {
    try url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
      .base64EncodedString()
  }

  private func coordinate(
    writing url: URL, options: NSFileCoordinator.WritingOptions, _ body: (URL) throws -> Void
  ) throws {
    var coordinationError: NSError?
    var bodyError: Error?
    NSFileCoordinator().coordinate(writingItemAt: url, options: options, error: &coordinationError)
    {
      do { try body($0) } catch { bodyError = error }
    }
    if let error = coordinationError ?? bodyError { throw error }
  }

  /// Runs [body], turning file errors into the contract's codes.
  private func guarded<T>(_ body: () throws -> T) throws -> T {
    do {
      return try body()
    } catch let error as BackupFolderError {
      throw error
    } catch {
      throw failure(code(for: error as NSError), error.localizedDescription)
    }
  }

  private func code(for error: NSError) -> String {
    switch (error.domain, error.code) {
    case (NSCocoaErrorDomain, NSFileWriteOutOfSpaceError), (NSPOSIXErrorDomain, Int(ENOSPC)):
      return "no_space"
    case (NSCocoaErrorDomain, NSFileNoSuchFileError), (NSCocoaErrorDomain, NSFileReadNoSuchFileError),
      (NSPOSIXErrorDomain, Int(ENOENT)):
      return "folder_missing"
    case (NSCocoaErrorDomain, NSFileWriteNoPermissionError),
      (NSCocoaErrorDomain, NSFileReadNoPermissionError),
      (NSCocoaErrorDomain, NSFileWriteVolumeReadOnlyError), (NSPOSIXErrorDomain, Int(EACCES)),
      (NSPOSIXErrorDomain, Int(EPERM)), (NSPOSIXErrorDomain, Int(EROFS)):
      return "permission_lost"
    default:
      if let underlying = error.userInfo[NSUnderlyingErrorKey] as? NSError {
        return code(for: underlying)
      }
      return "write_failed"
    }
  }
}

private func failure(_ code: String, _ message: String? = nil) -> BackupFolderError {
  BackupFolderError(code: code, message: message, details: nil)
}
