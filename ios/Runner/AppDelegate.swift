import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Let the app delegate carry notification-centre callbacks so a local
    // notification still shows while the app is open; FlutterAppDelegate
    // forwards them to the plugin that scheduled it.
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // Native ads use our own layout with a GADMediaView for the main
    // image/video asset (AdMob validator requirement).
    FLTGoogleMobileAdsPlugin.registerNativeAdFactory(
      engineBridge.pluginRegistry,
      factoryId: "listTile",
      nativeAdFactory: ListTileNativeAdFactory())
  }
}

// Native ad factory. The main image/video asset renders in a GADMediaView
// (AdMob validator requirement; an image view for the main asset fails
// validation), with headline/body/icon/CTA/ad badge bound as asset views.
import google_mobile_ads

class ListTileNativeAdFactory: NSObject, FLTNativeAdFactory {
  func createNativeAd(
    _ nativeAd: GADNativeAd,
    customOptions: [AnyHashable: Any]? = nil
  ) -> GADNativeAdView? {
    let adView = GADNativeAdView()
    adView.backgroundColor = .clear

    let mediaView = GADMediaView()
    mediaView.mediaContent = nativeAd.mediaContent
    mediaView.contentMode = .scaleAspectFill
    mediaView.clipsToBounds = true

    let iconView = UIImageView(image: nativeAd.icon?.image)
    iconView.contentMode = .scaleAspectFit
    iconView.isHidden = nativeAd.icon == nil

    let headlineLabel = UILabel()
    headlineLabel.text = nativeAd.headline
    headlineLabel.font = .boldSystemFont(ofSize: 16)
    headlineLabel.numberOfLines = 2

    let advertiserLabel = UILabel()
    advertiserLabel.text = nativeAd.advertiser
    advertiserLabel.font = .systemFont(ofSize: 12)
    advertiserLabel.isHidden = nativeAd.advertiser == nil

    let bodyLabel = UILabel()
    bodyLabel.text = nativeAd.body
    bodyLabel.font = .systemFont(ofSize: 13)
    bodyLabel.numberOfLines = 2
    bodyLabel.isHidden = nativeAd.body == nil

    let badgeLabel = UILabel()
    badgeLabel.text = " Ad "
    badgeLabel.font = .boldSystemFont(ofSize: 11)
    badgeLabel.textColor = .white
    badgeLabel.backgroundColor = UIColor(red: 0.976, green: 0.671, blue: 0, alpha: 1)
    badgeLabel.layer.cornerRadius = 3
    badgeLabel.clipsToBounds = true

    let ctaButton = UIButton(type: .system)
    ctaButton.setTitle(nativeAd.callToAction, for: .normal)
    ctaButton.titleLabel?.font = .boldSystemFont(ofSize: 15)
    ctaButton.isHidden = nativeAd.callToAction == nil
    ctaButton.isUserInteractionEnabled = false

    let titleStack = UIStackView(arrangedSubviews: [headlineLabel, advertiserLabel])
    titleStack.axis = .vertical
    titleStack.spacing = 2

    let headerStack = UIStackView(arrangedSubviews: [iconView, titleStack, badgeLabel])
    headerStack.axis = .horizontal
    headerStack.spacing = 10
    headerStack.alignment = .center
    iconView.widthAnchor.constraint(equalToConstant: 40).isActive = true
    iconView.heightAnchor.constraint(equalToConstant: 40).isActive = true

    let stack = UIStackView(
      arrangedSubviews: [headerStack, bodyLabel, mediaView, ctaButton])
    stack.axis = .vertical
    stack.spacing = 8
    stack.translatesAutoresizingMaskIntoConstraints = false
    adView.addSubview(stack)
    NSLayoutConstraint.activate([
      stack.leadingAnchor.constraint(equalTo: adView.leadingAnchor, constant: 12),
      stack.trailingAnchor.constraint(equalTo: adView.trailingAnchor, constant: -12),
      stack.topAnchor.constraint(equalTo: adView.topAnchor, constant: 12),
      stack.bottomAnchor.constraint(equalTo: adView.bottomAnchor, constant: -12),
    ])

    adView.mediaView = mediaView
    adView.headlineView = headlineLabel
    adView.bodyView = bodyLabel
    adView.iconView = iconView
    adView.advertiserView = advertiserLabel
    adView.callToActionView = ctaButton
    adView.nativeAd = nativeAd
    return adView
  }
}
