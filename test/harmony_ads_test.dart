import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix_studio/harmony_ads/harmony_ads_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Harmony Ads defaults to Google test ad units during development', () {
    expect(HarmonyAdsConfig.isProduction, isFalse);
    expect(HarmonyAdsConfig.androidBannerId, HarmonyAdsConfig.androidTestBannerId);
    expect(HarmonyAdsConfig.iosBannerId, HarmonyAdsConfig.iosTestBannerId);
  });

  test('production banner IDs are the supplied platform-specific IDs', () {
    expect(HarmonyAdsConfig.androidProductionBannerId,
        'ca-app-pub-1560027779835012/7392027866');
    expect(HarmonyAdsConfig.iosProductionBannerId,
        'ca-app-pub-1560027779835012/4824885919');
    expect(HarmonyAdsConfig.androidProductionBannerId,
        isNot(HarmonyAdsConfig.iosProductionBannerId));
  });

  test('Harmony Ads is restricted to native Android and iOS', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(HarmonyAdsConfig.isNativeMobile, isFalse);
    expect(HarmonyAdsConfig.bannerUnitId, isNull);

    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(HarmonyAdsConfig.isNativeMobile, isTrue);
    expect(HarmonyAdsConfig.bannerUnitId, HarmonyAdsConfig.androidTestBannerId);

    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(HarmonyAdsConfig.isNativeMobile, isTrue);
    expect(HarmonyAdsConfig.bannerUnitId, HarmonyAdsConfig.iosTestBannerId);
    debugDefaultTargetPlatformOverride = null;
  });
}
