import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'harmony_ads_config.dart';
import '../lumina_activity.dart';
import 'harmony_ads_service.dart';

/// Compact, bottom-docked adaptive banner. It occupies layout space only
/// after a valid provider banner has loaded; failures leave no empty panel.
class HarmonyAdsBanner extends StatefulWidget {
  const HarmonyAdsBanner({super.key});

  @override
  State<HarmonyAdsBanner> createState() => _HarmonyAdsBannerState();
}

class _HarmonyAdsBannerState extends State<HarmonyAdsBanner>
    with WidgetsBindingObserver {
  BannerAd? _banner;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _loading = false;
  bool _disposed = false;
  bool _privacyOptionsRequired = false;
  int _loadGeneration = 0;
  double _lastWidth = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (HarmonyAdsConfig.isNativeMobile) {
      _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
        _onConnectivityChanged,
        onError: (Object error) => debugPrint('Harmony Ads connectivity monitor: $error'),
      );
      unawaited(_initializeAndLoad());
    }
  }

  Future<void> _initializeAndLoad() async {
    final allowed = await HarmonyAdsService.initialize();
    final privacyRequired = await HarmonyAdsService.privacyOptionsRequired();
    if (_disposed || !mounted) return;
    setState(() => _privacyOptionsRequired = privacyRequired);
    if (allowed) await _loadBanner();
  }

  void _onConnectivityChanged(List<ConnectivityResult> results) {
    final online = results.any((result) => result != ConnectivityResult.none);
    // A network type is only a hint. The ad request still handles actual
    // internet reachability, captive portals and provider-side failures.
    if (online && _banner == null && !_loading) {
      unawaited(_loadBanner());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        HarmonyAdsService.canRequestAds &&
        _banner == null &&
        !_loading) {
      unawaited(_loadBanner());
    }
  }

  Future<void> _loadBanner() async {
    if (_disposed || !mounted || _loading ||
        !HarmonyAdsService.canRequestAds) return;
    final unitId = HarmonyAdsConfig.bannerUnitId;
    if (unitId == null) return;
    _loading = true;
    final generation = ++_loadGeneration;
    try {
      final width = (MediaQuery.sizeOf(context).width - 44).truncate().clamp(250, 1200).toInt();
      if (width <= 0) {
        _loading = false;
        return;
      }
      final size = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);
      if (size == null || _disposed || !mounted || generation != _loadGeneration) {
        _loading = false;
        return;
      }
      final next = BannerAd(
        adUnitId: unitId,
        request: const AdRequest(),
        size: size,
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (_disposed || !mounted || generation != _loadGeneration) {
              ad.dispose();
              return;
            }
            setState(() {
              _banner = ad as BannerAd;
              _loading = false;
            });
          },
          onPaidEvent: (ad, valueMicros, precision, currencyCode) {
            unawaited(LuminaActivity.recordAdMobPaidEvent(
              adUnitId: ad.adUnitId,
              valueMicros: valueMicros,
              currencyCode: currencyCode,
              precisionType: precision.name == 'publisherProvided' ? 'publisher_provided' : precision.name,
              mediationAdapter: ad.responseInfo?.mediationAdapterClassName,
            ));
          },
          onAdFailedToLoad: (ad, error) {
            ad.dispose();
            if (!_disposed && mounted && generation == _loadGeneration) {
              setState(() {
                _banner = null;
                _loading = false;
              });
              debugPrint('Harmony Ads banner unavailable: ${error.message}');
            }
          },
        ),
      );
      await next.load();
    } catch (error) {
      _loading = false;
      debugPrint('Harmony Ads banner request failed: $error');
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!HarmonyAdsConfig.isNativeMobile) return;
    final width = MediaQuery.sizeOf(context).width;
    if (_lastWidth != 0 && (width - _lastWidth).abs() > 1) {
      _loadGeneration++;
      _banner?.dispose();
      _banner = null;
      _loading = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && HarmonyAdsService.canRequestAds) {
          unawaited(_loadBanner());
        }
      });
    }
    _lastWidth = width;
  }

  @override
  Widget build(BuildContext context) {
    final ad = _banner;
    if (!HarmonyAdsConfig.isNativeMobile || (ad == null && !_privacyOptionsRequired)) {
      return const SizedBox.shrink();
    }
    // The editor Scaffold body is already wrapped in SafeArea. Do not apply
    // the iOS home-indicator inset twice.
    return Container(
        key: const ValueKey('harmony-ads-bottom-slot'),
        width: double.infinity,
        height: ad == null ? 40 : ad.size.height.toDouble() + 4,
        alignment: Alignment.center,
        color: const Color(0xFF101012),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (ad != null)
              SizedBox(
                width: ad.size.width.toDouble(),
                height: ad.size.height.toDouble(),
                child: AdWidget(key: const ValueKey('harmony-ads-banner'), ad: ad),
              ),
            if (_privacyOptionsRequired)
              IconButton(
                key: const ValueKey('harmony-ads-privacy-options'),
                tooltip: 'Ad privacy options',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(width: 40, height: 40),
                onPressed: HarmonyAdsService.showPrivacyOptions,
                icon: const Icon(Icons.privacy_tip_outlined, size: 17, color: Colors.white54),
              ),
          ],
        ),
      );
  }

  @override
  void dispose() {
    _disposed = true;
    _loadGeneration++;
    WidgetsBinding.instance.removeObserver(this);
    _connectivitySubscription?.cancel();
    _banner?.dispose();
    super.dispose();
  }
}
