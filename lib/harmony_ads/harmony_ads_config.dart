import 'package:flutter/foundation.dart';

/// Harmony Ads configuration.
///
/// The defaults are Google's public sample app/ad-unit IDs. They are safe for
/// development and MUST be replaced with LUMINA PIXEL's own AdMob IDs before
/// production monetization. No publisher credentials are embedded here.
abstract final class HarmonyAdsConfig {
  static const androidTestAppId = 'ca-app-pub-3940256099942544~3347511713';
  static const iosTestAppId = 'ca-app-pub-3940256099942544~1458002511';
  static const androidTestBannerId = 'ca-app-pub-3940256099942544/9214589741';
  static const iosTestBannerId = 'ca-app-pub-3940256099942544/2435281174';

  static const androidBannerId = String.fromEnvironment(
    'ADMOB_ANDROID_BANNER_ID',
    defaultValue: androidTestBannerId,
  );
  static const iosBannerId = String.fromEnvironment(
    'ADMOB_IOS_BANNER_ID',
    defaultValue: iosTestBannerId,
  );

  static const refreshTarget = Duration(seconds: 60);

  static bool get isNativeMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static String? get bannerUnitId => switch (defaultTargetPlatform) {
        TargetPlatform.android => androidBannerId,
        TargetPlatform.iOS => iosBannerId,
        _ => null,
      };
}
