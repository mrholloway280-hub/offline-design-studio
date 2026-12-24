import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Privacy-aware event reporting for the LUMINA PIXEL usage and owner-reward
/// engine. Events are ignored when the user is signed out or has not opted in.
abstract final class LuminaActivity {
  static final Random _random = Random.secure();

  static String _eventKey() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  static String get _platform {
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      TargetPlatform.windows => 'windows',
      TargetPlatform.macOS => 'macos',
      TargetPlatform.linux => 'linux',
      _ => 'unknown',
    };
  }

  static Future<void> recordSessionStarted() async {
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) return;
      final profile = await client.from('lumina_profiles')
          .select('analytics_consent')
          .eq('user_id', user.id)
          .maybeSingle();
      if (profile?['analytics_consent'] != true) return;
      await client.from('lumina_usage_events').insert({
        'user_id': user.id,
        'event_name': 'session_started',
        'platform': _platform,
        'properties': <String, Object?>{},
      });
    } catch (error) {
      debugPrint('LUMINA session analytics skipped: $error');
    }
  }

  static Future<void> recordAdMobPaidEvent({
    required String adUnitId,
    required double valueMicros,
    required String currencyCode,
    required String precisionType,
    String? mediationAdapter,
  }) async {
    try {
      final client = Supabase.instance.client;
      if (client.auth.currentSession == null) return;
      await client.rpc('lumina_record_admob_paid_event', params: {
        'p_event_key': _eventKey(),
        'p_ad_unit_id': adUnitId,
        'p_value_micros': valueMicros.round(),
        'p_currency_code': currencyCode.toUpperCase(),
        'p_precision_type': precisionType,
        'p_platform': _platform,
        'p_mediation_adapter': mediationAdapter,
      });
    } catch (error) {
      debugPrint('LUMINA AdMob paid-event telemetry skipped: $error');
    }
  }

  static Future<void> record(
    String eventName, {
    Map<String, Object?> properties = const {},
  }) async {
    try {
      final client = Supabase.instance.client;
      if (client.auth.currentSession == null) return;
      final safeProperties = <String, Object?>{};
      for (final entry in properties.entries.take(12)) {
        final key = entry.key;
        final value = entry.value;
        if (key.length > 48) continue;
        if (value is String) {
          safeProperties[key] = value.length > 80 ? value.substring(0, 80) : value;
        } else if (value is num || value is bool || value == null) {
          safeProperties[key] = value;
        }
      }
      await client.rpc('lumina_record_activity_event', params: {
        'p_event_key': _eventKey(),
        'p_event_name': eventName,
        'p_platform': _platform,
        'p_properties': safeProperties,
      });
    } catch (error) {
      // Analytics must never interrupt offline editing or exports.
      debugPrint('LUMINA activity event skipped: $error');
    }
  }
}
