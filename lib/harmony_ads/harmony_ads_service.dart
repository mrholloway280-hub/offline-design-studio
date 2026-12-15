import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'harmony_ads_config.dart';

/// Shared consent and SDK lifecycle for Android and iOS.
///
/// Ad eligibility and impression/revenue reporting remain provider-owned.
/// This service never records an impression or estimates earnings locally.
abstract final class HarmonyAdsService {
  static Future<bool>? _initialization;
  static bool _canRequestAds = false;

  static bool get canRequestAds => _canRequestAds;

  static Future<bool> initialize() {
    if (!HarmonyAdsConfig.isNativeMobile) return Future.value(false);
    return _initialization ??= _initialize();
  }

  static Future<bool> _initialize() async {
    try {
      await MobileAds.instance.initialize();
      final completed = Completer<void>();
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () async {
          try {
            ConsentForm.loadAndShowConsentFormIfRequired((_) {
              if (!completed.isCompleted) completed.complete();
            });
          } catch (_) {
            if (!completed.isCompleted) completed.complete();
          }
        },
        (_) {
          if (!completed.isCompleted) completed.complete();
        },
      );
      // Do not hold the editor startup if the consent service is unreachable.
      await completed.future.timeout(
        const Duration(seconds: 8),
        onTimeout: () {},
      );
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        try {
          final status = await AppTrackingTransparency.trackingAuthorizationStatus;
          if (status == TrackingStatus.notDetermined) {
            await AppTrackingTransparency.requestTrackingAuthorization();
          }
        } catch (error) {
          debugPrint('Harmony Ads tracking authorization unavailable: $error');
        }
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        try {
          final trackingStatus =
              await AppTrackingTransparency.trackingAuthorizationStatus;
          if (trackingStatus == TrackingStatus.notDetermined) {
            await AppTrackingTransparency.requestTrackingAuthorization();
          }
        } catch (error) {
          debugPrint('Harmony Ads ATT request unavailable: $error');
        }
      }
      _canRequestAds =
          await ConsentInformation.instance.canRequestAds().timeout(
        const Duration(seconds: 3),
        onTimeout: () => false,
      );
      return _canRequestAds;
    } catch (error) {
      debugPrint('Harmony Ads initialization unavailable: $error');
      _canRequestAds = false;
      return false;
    }
  }

  static Future<bool> refreshConsent() async {
    if (!HarmonyAdsConfig.isNativeMobile) return false;
    try {
      final completer = Completer<void>();
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () async {
          ConsentForm.loadAndShowConsentFormIfRequired((_) {
            if (!completer.isCompleted) completer.complete();
          });
        },
        (_) {
          if (!completer.isCompleted) completer.complete();
        },
      );
      await completer.future.timeout(const Duration(seconds: 8));
      _canRequestAds = await ConsentInformation.instance.canRequestAds();
    } catch (error) {
      debugPrint('Harmony Ads consent refresh failed: $error');
      _canRequestAds = false;
    }
    return _canRequestAds;
  }

  static Future<bool> privacyOptionsRequired() async {
    if (!HarmonyAdsConfig.isNativeMobile) return false;
    try {
      return await ConsentInformation.instance
              .getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      return false;
    }
  }

  static Future<void> showPrivacyOptions() async {
    if (!HarmonyAdsConfig.isNativeMobile) return;
    try {
      ConsentForm.showPrivacyOptionsForm((error) async {
        if (error != null) {
          debugPrint('Harmony Ads privacy options: ${error.message}');
        }
        _canRequestAds = await ConsentInformation.instance.canRequestAds();
      });
    } catch (error) {
      debugPrint('Harmony Ads privacy options unavailable: $error');
    }
  }
}
