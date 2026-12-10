import Flutter
import UIKit

/// Letter files other apps open with Laternote. Remembers the latest one
/// until Dart takes it, reads it off the main thread and then deletes the
/// copy iOS made for the app.
final class OpenedFiles: NSObject, FlutterPlugin, FlutterSceneLifeCycleDelegate,
  OpenedFilesHostApi
{
  private let lock = NSLock()
  private var pending: URL?
  private var flutterApi: OpenedFilesFlutterApi?

  static func register(with registrar: FlutterPluginRegistrar) {
    let instance = OpenedFiles()
    OpenedFilesHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: instance)
    instance.flutterApi = OpenedFilesFlutterApi(binaryMessenger: registrar.messenger())
    registrar.addSceneDelegate(instance)
  }

  func scene(
    _ scene: UIScene, willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions?
  ) -> Bool {
    guard let url = connectionOptions?.urlContexts.first?.url, url.isFileURL else {
      return false
    }
    // Dart takes it when it starts.
    remember(url)
    return true
  }

  func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) -> Bool {
    guard let url = URLContexts.first?.url, url.isFileURL else { return false }
    remember(url)
    Task { @MainActor [flutterApi] in
      // Dart also takes the file when it starts, so a missed call loses
      // nothing.
      try? await flutterApi?.fileOpened()
    }
    return true
  }

  func takeOpenedFile(maxBytes: Int64) throws -> FlutterStandardTypedData? {
    lock.lock()
    let url = pending
    pending = nil
    lock.unlock()
    guard let url else { return nil }
    defer { try? FileManager.default.removeItem(at: url) }
    do {
      let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
      if size > maxBytes { throw PigeonError(code: "too_large", message: nil, details: nil) }
      let data = try Data(contentsOf: url)
      if data.count > maxBytes {
        throw PigeonError(code: "too_large", message: nil, details: nil)
      }
      return FlutterStandardTypedData(bytes: data)
    } catch let error as PigeonError {
      throw error
    } catch {
      throw PigeonError(code: "unreadable", message: error.localizedDescription, details: nil)
    }
  }

  private func remember(_ url: URL) {
    lock.lock()
    pending = url
    lock.unlock()
  }
}
