import Flutter
import UIKit
import GoogleMaps
import flutter_config

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // SECURITY: Initialize Google Maps with API Key
    let mapsKey = FlutterConfigPlugin.env(for: "GOOGLE_MAPS_API_KEY") ?? "EMPTY_KEY"
    GMSServices.provideAPIKey(mapsKey)
    
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
