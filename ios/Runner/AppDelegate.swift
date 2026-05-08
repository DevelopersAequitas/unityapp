import Flutter
import UIKit
import UserNotifications
import GoogleMaps
import ZohoDeskPortalSDK

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Register for remote notifications (APNS)
    UNUserNotificationCenter.current().delegate = self
    application.registerForRemoteNotifications()
    
    // Google Maps API Key
    GMSServices.provideAPIKey("AIzaSyA8U8rrNjyb8mESEltLkwXysxUXn6gVPQ4")
    
    // Initialize Zoho Desk ASAP SDK
    ZDPortalSDK.initialize(orgId: "60038755039", appId: "edbsn4e3e91b7832e3c5ed567ee846dcce59bad9c8ed53fc6c01822649ed3a9f5c983", dataCenter: .IN)
    
    let controller : FlutterViewController = window?.rootViewController as! FlutterViewController
    let zohoChannel = FlutterMethodChannel(name: "com.unity.unity/zoho_asap",
                                              binaryMessenger: controller.binaryMessenger)
    zohoChannel.setMethodCallHandler({
      (call: FlutterMethodCall, result: @escaping FlutterResult) -> Void in
      if call.method == "showHome" {
        ZDPortalHome.show(parentViewController: controller)
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    })

    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
  
  // Handle APNS token registration
  override func application(
    _ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
  ) {
    super.application(application, didRegisterForRemoteNotificationsWithDeviceToken: deviceToken)
  }
  
  // Handle APNS registration failure
  override func application(
    _ application: UIApplication,
    didFailToRegisterForRemoteNotificationsWithError error: Error
  ) {
    super.application(application, didFailToRegisterForRemoteNotificationsWithError: error)
  }
}

