import Flutter
import UIKit
import UserNotifications
import GoogleMaps
import ZohoDeskPortalCore
import ZohoDeskPortalAPIKit
import ZohoDeskPortalConfiguration
import PageSense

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
    ZohoDeskPortalSDK.initialize(orgID: "60038755039", appID: "edbsn4e3e91b7832e3c5ed567ee846dcce59bad9c8ed53fc6c01822649ed3a9f5c983", dataCenter: ZDPDataCenter.IN)
    
    // Initialize Zoho PageSense SDK
    PageSense.init(apiKey: "peersglobal:2d260dbbe0ad40d8b96a51cb044d7806:1:IN")

    // Custom theme for Zoho Desk ASAP
    ZDPThemeManager.updateLightTheme(theme: UnityZohoTheme())
    
    let controller : FlutterViewController = window?.rootViewController as! FlutterViewController
    let zohoChannel = FlutterMethodChannel(name: "com.unity.unity/zoho_asap",
                                              binaryMessenger: controller.binaryMessenger)
    zohoChannel.setMethodCallHandler({
      (call: FlutterMethodCall, result: @escaping FlutterResult) -> Void in
      if call.method == "showHome" {
        ZDPortalHome.show()
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    })

    let pagesenseChannel = FlutterMethodChannel(name: "com.unity.unity/zoho_pagesense",
                                              binaryMessenger: controller.binaryMessenger)
    pagesenseChannel.setMethodCallHandler({
      (call: FlutterMethodCall, result: @escaping FlutterResult) -> Void in
      if call.method == "addUserInfo" {
        guard let args = call.arguments as? [String: Any] else {
          result(nil)
          return
        }
        let email = args["email"] as? String ?? ""
        let firstName = args["firstName"] as? String ?? ""
        let phone = args["phone"] as? String ?? ""
        
        let userInfo = PageSense.getUserInfoInstance()
        if !email.isEmpty { userInfo?.setEmail(email) }
        if !firstName.isEmpty { userInfo?.setFirstname(firstName) }
        if !phone.isEmpty { userInfo?.setPhone(phone) }
        PageSense.addUserInfo()
        result(nil)
      } else if call.method == "addEvent" {
        guard let args = call.arguments as? [String: Any] else {
          result(nil)
          return
        }
        let eventName = args["eventName"] as? String ?? "Unknown_Event"
        let attributes = args["attributes"] as? [String: Any] ?? [:]
        
        PageSense.addEvent(eventName, attributes: attributes)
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

// Custom theme for Zoho Desk ASAP SDK
class UnityZohoTheme: ZDPThemeProtocol {
    // Brand blue color
    var themeColor: UIColor = UIColor(red: 0/255, green: 71/255, blue: 171/255, alpha: 1.0)
    
    // Header styling
    var navigationBarBackgroundColor: UIColor = UIColor(red: 0/255, green: 71/255, blue: 171/255, alpha: 1.0)
    var navigationBarTextColor: UIColor = .white
    var navigationBarButtonColor: UIColor = .white
    
    // Text colors
    var primaryTextColor: UIColor = UIColor(red: 31/255, green: 41/255, blue: 55/255, alpha: 1.0)
    var secondaryTextColor: UIColor = UIColor(red: 107/255, green: 114/255, blue: 128/255, alpha: 1.0)
    
    // Background colors
    var primaryBackgroundColor: UIColor = .white
    var secondaryBackgroundColor: UIColor = UIColor(red: 245/255, green: 247/255, blue: 250/255, alpha: 1.0)
}

