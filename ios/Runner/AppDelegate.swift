import Flutter
import GoogleMaps
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // La clave de Google Maps llega del Info.plist (GMSApiKey), que la toma de
    // ios/Flutter/Secretos.xcconfig (fuera de git). Sin clave el mapa queda
    // vacío, pero la app no se cae.
    if let clave = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String,
      !clave.isEmpty, !clave.hasPrefix("$(")
    {
      GMSServices.provideAPIKey(clave)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
