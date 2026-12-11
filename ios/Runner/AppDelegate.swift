import Flutter
import GoogleMaps
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  /// ¿El build trae clave de Google Maps? Sin ella no se inicializa el SDK
  /// y los mapas no se dibujan (lo pregunta `ConfiguracionMapa`).
  private var conClaveGoogle = false

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // La clave de Google Maps llega del Info.plist (GMSApiKey), que la toma de
    // ios/Flutter/Secretos.xcconfig (fuera de git). Sin clave la app no se
    // cae y los mapas se dibujan con el respaldo.
    if let clave = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String,
      !clave.isEmpty, !clave.hasPrefix("$(")
    {
      GMSServices.provideAPIKey(clave)
      conClaveGoogle = true
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // Solo dice si hay clave; la clave no sale del lado nativo.
    if let registrador = engineBridge.pluginRegistry.registrar(forPlugin: "AgroYaMapas") {
      let canal = FlutterMethodChannel(
        name: "com.agrocom.agroya/mapas", binaryMessenger: registrador.messenger())
      canal.setMethodCallHandler { [weak self] llamada, resultado in
        if llamada.method == "tieneClaveGoogle" {
          resultado(self?.conClaveGoogle ?? false)
        } else {
          resultado(FlutterMethodNotImplemented)
        }
      }
    }
  }
}
