import 'package:flutter/foundation.dart';

/// Harmony Ads environment configuration.
///
/// Development uses Google's official test banner units by default. Set
/// --dart-define=ADMOB_ENV=production only for an approved production release.
abstract final class HarmonyAdsConfig {
  static const environment = String.fromEnvironment(
    'ADMOB_ENV',
    defaultValue: 'development',
  );
  static const isProduction = environment == 'production';

  static const androidTestBannerId = 'ca-app-pub-3940256099942544/9214589741';
  static const iosTestBannerId = 'ca-app-pub-3940256099942544/2435281174';

  // Publisher-provided production units. Platform selection below keeps them
  // separate and prevents Android/iOS credentials from being interchanged.
  static const androidProductionBannerId = 'ca-app-pub-1560027779835012/7392027866';
  static const iosProductionBannerId = 'ca-app-pub-1560027779835012/4824885919';

  static const androidBannerId = String.fromEnvironment(
    'ADMOB_ANDROID_BANNER_ID',
    defaultValue: isProduction ? androidProductionBannerId : androidTestBannerId,
  );
  static const iosBannerId = String.fromEnvironment(
    'ADMOB_IOS_BANNER_ID',
    defaultValue: isProduction ? iosProductionBannerId : iosTestBannerId,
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
