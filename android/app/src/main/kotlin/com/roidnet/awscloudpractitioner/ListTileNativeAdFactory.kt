package com.roidnet.awscloudpractitioner

import android.view.LayoutInflater
import android.view.View
import android.widget.Button
import android.widget.ImageView
import android.widget.TextView
import com.google.android.gms.ads.nativead.MediaView
import com.google.android.gms.ads.nativead.NativeAd
import com.google.android.gms.ads.nativead.NativeAdView
import io.flutter.plugins.googlemobileads.NativeAdFactory

/**
 * Builds the native ad view. The main image/video asset is bound to a
 * [MediaView] via [NativeAdView.setMediaView] (AdMob validator requirement;
 * an ImageView for the main asset fails validation).
 */
class ListTileNativeAdFactory(private val layoutInflater: LayoutInflater) : NativeAdFactory {
    override fun createNativeAd(
        nativeAd: NativeAd,
        customOptions: MutableMap<String, Any>?
    ): NativeAdView {
        val adView = layoutInflater.inflate(
            R.layout.native_ad_layout, null
        ) as NativeAdView

        val mediaView = adView.findViewById<MediaView>(R.id.ad_media)
        adView.mediaView = mediaView
        mediaView.mediaContent = nativeAd.mediaContent

        val headline = adView.findViewById<TextView>(R.id.ad_headline)
        headline.text = nativeAd.headline
        adView.headlineView = headline

        val body = adView.findViewById<TextView>(R.id.ad_body)
        body.text = nativeAd.body
        body.visibility = if (nativeAd.body == null) View.GONE else View.VISIBLE
        adView.bodyView = body

        val icon = adView.findViewById<ImageView>(R.id.ad_app_icon)
        icon.setImageDrawable(nativeAd.icon?.drawable)
        icon.visibility = if (nativeAd.icon == null) View.GONE else View.VISIBLE
        adView.iconView = icon

        val advertiser = adView.findViewById<TextView>(R.id.ad_advertiser)
        advertiser.text = nativeAd.advertiser
        advertiser.visibility =
            if (nativeAd.advertiser == null) View.GONE else View.VISIBLE
        adView.advertiserView = advertiser

        val cta = adView.findViewById<Button>(R.id.ad_call_to_action)
        cta.text = nativeAd.callToAction
        cta.visibility =
            if (nativeAd.callToAction == null) View.GONE else View.VISIBLE
        adView.callToActionView = cta

        adView.setNativeAd(nativeAd)
        return adView
    }
}
