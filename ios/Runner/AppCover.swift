import Flutter
import UIKit

/// Covers the app with its launch screen whenever it stops being active while
/// the app lock is on, so the app switcher never shows its content. Native,
/// because iOS takes its snapshot without waiting for Flutter to draw.
final class AppCover: NSObject, FlutterPlugin, AppCoverHostApi {
  private var enabled = false
  private var covers: [UIView] = []

  static func register(with registrar: FlutterPluginRegistrar) {
    let instance = AppCover()
    AppCoverHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: instance)
    NotificationCenter.default.addObserver(
      instance, selector: #selector(cover(_:)), name: UIScene.willDeactivateNotification,
      object: nil)
  }

  func setEnabled(enabled: Bool) throws {
    self.enabled = enabled
  }

  /// Dart asks for this after drawing the lock screen if the app locked
  /// meanwhile, so the old content isn't seen on the way back.
  func uncover() throws {
    // A late call, after the app was left again.
    guard UIApplication.shared.applicationState == .active else { return }
    covers.forEach { $0.removeFromSuperview() }
    covers = []
  }

  @objc private func cover(_ notification: Notification) {
    guard enabled, covers.isEmpty, let scene = notification.object as? UIWindowScene else {
      return
    }
    for window in scene.windows {
      let launch = UIStoryboard(name: "LaunchScreen", bundle: nil)
      guard let cover = launch.instantiateInitialViewController()?.view else { continue }
      cover.frame = window.bounds
      cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      cover.accessibilityElementsHidden = true
      window.addSubview(cover)
      covers.append(cover)
    }
  }
}
