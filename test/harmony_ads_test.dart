import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix_studio/harmony_ads/harmony_ads_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Harmony Ads uses the provider-permitted 60 second refresh target', () {
    expect(HarmonyAdsConfig.refreshTarget, const Duration(seconds: 60));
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
