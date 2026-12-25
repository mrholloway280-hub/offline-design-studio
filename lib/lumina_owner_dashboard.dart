import 'dart:math';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _ownerRed = Color(0xFF8B0A01);
const _ownerBg = Color(0xFF111111);
const _ownerPanel = Color(0xFF1B1716);
const _ownerBorder = Color(0xFF3A2422);

class LuminaOwnerRewardsDashboard extends StatefulWidget {
  const LuminaOwnerRewardsDashboard({super.key});

  @override
  State<LuminaOwnerRewardsDashboard> createState() => _LuminaOwnerRewardsDashboardState();
}

class _LuminaOwnerRewardsDashboardState extends State<LuminaOwnerRewardsDashboard> {
  final SupabaseClient _client = Supabase.instance.client;
  bool _loading = true;
  bool _paystackChecking = false;
  String? _paystackStatus;
  String? _error;
  Map<String, dynamic> _summary = {};
  Map<String, dynamic> _settings = {};
  List<Map<String, dynamic>> _rules = [];
  List<Map<String, dynamic>> _ledger = [];
  List<Map<String, dynamic>> _withdrawals = [];
  List<Map<String, dynamic>> _events = [];
  List<Map<String, dynamic>> _designers = [];
  List<Map<String, dynamic>> _topTools = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _verifyPaystackConnection() async {
    final user = _client.auth.currentUser;
    final session = _client.auth.currentSession;
    if (user == null || session == null) {
      _message('Please sign in to the owner account before checking Paystack.');
      return;
    }
    if (user.appMetadata['lumina_role'] != 'owner') {
      _message('Only the verified owner account can check the Paystack connection.');
      return;
    }
    setState(() {
      _paystackChecking = true;
      _paystackStatus = null;
    });
    try {
      // Supabase Flutter attaches the current session JWT and project API key.
      // Never copy or expose the owner's access token in the UI.
      final response = await _client.functions.invoke(
        'lumina-paystack',
        body: {'action': 'verify_connection'},
      );
      final data = response.data;
      final payload = data is Map
          ? Map<String, dynamic>.from(data)
          : <String, dynamic>{'message': data.toString()};
      final message = (payload['message'] ??
          payload['error'] ??
          'Paystack connection check completed (HTTP ${response.status}).').toString();
      if (!mounted) return;
      setState(() => _paystackStatus = message);
      _message(message);
    } on FunctionException catch (error) {
      final detail = error.details?.toString() ?? error.reasonPhrase ?? 'Request failed.';
      if (mounted) {
        setState(() => _paystackStatus = 'Paystack check failed: $detail');
        _message('Paystack check failed: $detail');
      }
    } catch (error) {
      if (mounted) {
        setState(() => _paystackStatus = 'Paystack check failed: $error');
        _message('Paystack check failed: $error');
      }
    } finally {
      if (mounted) setState(() => _paystackChecking = false);
    }
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() { _loading = true; _error = null; });
    try {
      final user = _client.auth.currentUser;
      if (user == null || user.appMetadata['lumina_role'] != 'owner') {
        throw StateError('This private dashboard is available to the verified owner account only.');
      }
      final since = DateTime.now().subtract(const Duration(days: 7)).toUtc().toIso8601String();
      final summary = await _client.rpc('lumina_owner_dashboard_summary');
      final settings = await _client.from('lumina_owner_reward_settings')
          .select().eq('singleton', true).single();
      final rules = await _client.from('lumina_owner_reward_rules')
          .select().order('activity_name');
      final ledger = await _client.from('lumina_owner_reward_ledger')
          .select().order('created_at', ascending: false).limit(12);
      final withdrawals = await _client.from('lumina_owner_withdrawals')
          .select().order('requested_at', ascending: false).limit(8);
      final events = await _client.from('lumina_activity_events')
          .select('event_name,occurred_at,verification_status,points_awarded,properties')
          .gte('occurred_at', since).order('occurred_at');
      final leaderboard = await _client.rpc('lumina_owner_activity_leaderboard');
      _summary = Map<String, dynamic>.from(summary as Map);
      _settings = Map<String, dynamic>.from(settings as Map);
      _rules = (rules as List).map((v) => Map<String, dynamic>.from(v as Map)).toList();
      _ledger = (ledger as List).map((v) => Map<String, dynamic>.from(v as Map)).toList();
      _withdrawals = (withdrawals as List).map((v) => Map<String, dynamic>.from(v as Map)).toList();
      _events = (events as List).map((v) => Map<String, dynamic>.from(v as Map)).toList();
      final leaderboardMap = Map<String, dynamic>.from(leaderboard as Map);
      _designers = (leaderboardMap['designers'] as List? ?? const []).map((v) => Map<String, dynamic>.from(v as Map)).toList();
      _topTools = (leaderboardMap['tools'] as List? ?? const []).map((v) => Map<String, dynamic>.from(v as Map)).toList();
    } catch (error) {
      _error = error.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  double _number(String key) => (_summary[key] as num?)?.toDouble() ?? 0;
  String _money(String key) => 'USD ' + _number(key).toStringAsFixed(2);
  String _points(String key) => _number(key).toStringAsFixed(2);

  String _requestUuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    return hex.substring(0, 8) + '-' + hex.substring(8, 12) + '-' + hex.substring(12, 16) + '-' + hex.substring(16, 20) + '-' + hex.substring(20);
  }

  Future<void> _convertPoints() async {
    final maxPoints = _number('funded_redeemable_points');
    if (maxPoints <= 0) {
      _message('There are no funded points available to convert yet.');
      return;
    }
    final controller = TextEditingController(text: maxPoints.toStringAsFixed(2));
    final points = await showDialog<double>(context: context, builder: (dialogContext) => AlertDialog(
      backgroundColor: _ownerPanel,
      title: const Text('Convert funded points'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Available funded points: ' + maxPoints.toStringAsFixed(2)),
        const SizedBox(height: 12),
        TextField(controller: controller, keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Points to convert')),
        const SizedBox(height: 8),
        const Text('Only points backed by the available reward fund can be converted to withdrawable USD.',
          style: TextStyle(color: Colors.white60, fontSize: 11)),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('CANCEL')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, double.tryParse(controller.text.trim())), child: const Text('CONVERT')),
      ],
    ));
    if (points == null) return;
    if (points <= 0 || points > maxPoints) {
      _message('Enter a value within the funded points available.');
      return;
    }
    try {
      final result = await _client.rpc('lumina_owner_convert_funded_points', params: {
        'p_points': points,
        'p_request_key': _requestUuid(),
      });
      await _load();
      final converted = (result as Map)['amount_usd'];
      _message('Converted to USD ' + converted.toString() + '. This is withdrawable only after a payout provider is configured.');
    } catch (error) {
      _message('Conversion failed: ' + error.toString());
    }
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> _editSettings() async {
    final rate = TextEditingController(text: (_settings['usd_per_point'] ?? 1).toString());
    final allocation = TextEditingController(text: (_settings['ad_revenue_allocation_percent'] ?? 20).toString());
    final ok = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      backgroundColor: _ownerPanel,
      title: const Text('Reward fund settings'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: rate, keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'USD value per activity point')),
        const SizedBox(height: 12),
        TextField(controller: allocation, keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Settled AdMob revenue allocation (%)')),
        const SizedBox(height: 10),
        const Text('Changing the point valuation does not create funds. Only settled revenue can fund redemptions.',
          style: TextStyle(color: Colors.white60, fontSize: 12)),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('CANCEL')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('SAVE')),
      ],
    ));
    if (ok != true) return;
    final parsedRate = double.tryParse(rate.text.trim());
    final parsedAllocation = double.tryParse(allocation.text.trim());
    if (parsedRate == null || parsedRate <= 0 || parsedAllocation == null ||
        parsedAllocation < 0 || parsedAllocation > 100) {
      _message('Enter a positive USD rate and an allocation between 0 and 100%.');
      return;
    }
    try {
      await _client.from('lumina_owner_reward_settings').update({
        'usd_per_point': parsedRate,
        'ad_revenue_allocation_percent': parsedAllocation,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
        'updated_by': _client.auth.currentUser!.id,
      }).eq('singleton', true);
      await _load();
      _message('Reward settings updated.');
    } catch (error) {
      _message('Could not update settings: ' + error.toString());
    }
  }

  Future<void> _editRule(Map<String, dynamic> rule) async {
    final points = TextEditingController(text: rule['points_per_event'].toString());
    final daily = TextEditingController(text: rule['daily_limit'].toString());
    final cooldown = TextEditingController(text: rule['cooldown_seconds'].toString());
    var enabled = rule['enabled'] == true;
    final result = await showDialog<Map<String, dynamic>>(context: context, builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        backgroundColor: _ownerPanel,
        title: Text((rule['activity_name'] as String).replaceAll('_', ' ').toUpperCase()),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: points, keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Points per qualifying activity')),
          TextField(controller: daily, keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Maximum per user per day')),
          TextField(controller: cooldown, keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Cooldown (seconds)')),
          SwitchListTile(value: enabled, onChanged: (value) => setDialogState(() => enabled = value),
            contentPadding: EdgeInsets.zero, title: const Text('Reward this activity')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('CANCEL')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, {
            'points_per_event': double.tryParse(points.text.trim()),
            'daily_limit': int.tryParse(daily.text.trim()),
            'cooldown_seconds': int.tryParse(cooldown.text.trim()),
            'enabled': enabled,
          }), child: const Text('SAVE')),
        ],
      ),
    ));
    if (result == null) return;
    final pointsValue = result['points_per_event'];
    final dailyValue = result['daily_limit'];
    final cooldownValue = result['cooldown_seconds'];
    if (pointsValue is! num || dailyValue is! int || cooldownValue is! int ||
        pointsValue < 0 || dailyValue < 0 || dailyValue > 1000 ||
        cooldownValue < 0 || cooldownValue > 86400) {
      _message('Check the points, daily limit and cooldown values.');
      return;
    }
    try {
      await _client.from('lumina_owner_reward_rules').update({
        ...result, 'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('activity_name', rule['activity_name']);
      await _load();
      _message('Activity reward rule updated.');
    } catch (error) {
      _message('Could not update reward rule: ' + error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _ownerBg,
      appBar: AppBar(
        backgroundColor: _ownerBg, foregroundColor: Colors.white,
        title: const Text('OWNER CONTROL', style: TextStyle(fontSize: 14, letterSpacing: 1.5, fontWeight: FontWeight.w800)),
        actions: [IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh_rounded), tooltip: 'Refresh')],
      ),
      body: _loading
        ? const Center(child: CircularProgressIndicator(color: _ownerRed))
        : _error != null
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.lock_outline, color: _ownerRed, size: 34),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 16),
              OutlinedButton(onPressed: _load, child: const Text('RETRY')),
            ])))
          : RefreshIndicator(onRefresh: _load, color: _ownerRed, child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              children: [
                const Text('LUMINA PIXEL', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 2)),
                const SizedBox(height: 4),
                const Text('Platform performance • owner rewards • settled revenue',
                  style: TextStyle(color: Colors.white54, fontSize: 11)),
                const SizedBox(height: 18),
                _section('PLATFORM ANALYTICS'),
                GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: MediaQuery.sizeOf(context).width > 650 ? 4 : 2,
                  childAspectRatio: 1.75, crossAxisSpacing: 10, mainAxisSpacing: 10,
                  children: [
                    _metric('Registered users', _number('registered_users').toStringAsFixed(0), Icons.people_outline),
                    _metric('Active today', _number('daily_active_users').toStringAsFixed(0), Icons.bolt_outlined),
                    _metric('Active 7 days', _number('weekly_active_users').toStringAsFixed(0), Icons.calendar_view_week),
                    _metric('Active 30 days', _number('monthly_active_users').toStringAsFixed(0), Icons.calendar_month_outlined),
                    _metric('Verified activities', _number('verified_activity_events').toStringAsFixed(0), Icons.verified_outlined),
                    _metric('Completed designs', _number('completed_designs').toStringAsFixed(0), Icons.check_circle_outline),
                    _metric('Exports', _number('exports').toStringAsFixed(0), Icons.file_upload_outlined),
                    _metric('New users (30d)', _number('new_users_30d').toStringAsFixed(0), Icons.person_add_alt),
                    _metric('Consented sessions (30d)', _number('consented_sessions_30d').toStringAsFixed(0), Icons.login_rounded),
                    _metric('Consented users (30d)', _number('consented_session_users_30d').toStringAsFixed(0), Icons.people_alt_outlined),
                  ]),
                const SizedBox(height: 20),
                _section('OWNER REWARD WALLET', trailing: TextButton.icon(
                  onPressed: _editSettings, icon: const Icon(Icons.tune, size: 16), label: const Text('SETTINGS'))),
                GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: MediaQuery.sizeOf(context).width > 650 ? 3 : 2,
                  childAspectRatio: 1.7, crossAxisSpacing: 10, mainAxisSpacing: 10,
                  children: [
                    _metric('Lifetime activity points', _points('lifetime_activity_points'), Icons.stars_outlined),
                    _metric('Funded redeemable points', _points('funded_redeemable_points'), Icons.verified_outlined),
                    _metric('Reward fund available', _money('available_fund_usd'), Icons.account_balance_wallet_outlined),
                    _metric('Withdrawable USD', _money('available_withdrawal_usd'), Icons.account_balance_outlined),
                    _metric('Withdrawn', _money('withdrawn_usd'), Icons.payments_outlined),
                    _metric('AdMob SDK estimate (USD)', _money('sdk_paid_event_estimate_usd'), Icons.receipt_long_outlined),
                    _metric('Estimated AdMob report', _money('estimated_ad_revenue_usd'), Icons.insights_outlined),
                    _metric('Finalized AdMob', _money('finalized_ad_revenue_usd'), Icons.fact_check_outlined),
                    _metric('Settled AdMob', _money('settled_ad_revenue_usd'), Icons.verified_user_outlined),
                  ]),
                const SizedBox(height: 8),
                Align(alignment: Alignment.centerRight, child: FilledButton.icon(
                  onPressed: _convertPoints,
                  icon: const Icon(Icons.currency_exchange, size: 17),
                  label: const Text('CONVERT FUNDED POINTS'),
                  style: FilledButton.styleFrom(backgroundColor: _ownerRed, foregroundColor: Colors.white),
                )),
                const SizedBox(height: 8),
                _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('1 point = ' + (_settings['usd_per_point'] ?? 1).toString() + ' USD',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  Text('Reward-fund allocation: ' + (_settings['ad_revenue_allocation_percent'] ?? 20).toString() + '% of verified settled AdMob revenue.',
                    style: const TextStyle(color: Colors.white60, fontSize: 11)),
                  const SizedBox(height: 8),
                  const Text('Activity points are not cash. Redeemable value is limited by settled funds actually available.',
                    style: TextStyle(color: Colors.white54, fontSize: 11)),
                ])),
                const SizedBox(height: 20),
                _section('ACTIVITY REWARD RULES'),
                ..._rules.map(_ruleTile),
                const SizedBox(height: 20),
                _section('LAST 7 DAYS • VERIFIED ACTIVITY'),
                _activityChart(),
                const SizedBox(height: 20),
                _section('TOP DESIGNERS • 30 DAYS'),
                if (_designers.isEmpty) _empty('No verified designer activity yet.')
                else ..._designers.asMap().entries.map((entry) => _designerTile(entry.key + 1, entry.value)),
                const SizedBox(height: 16),
                _section('MOST USED TOOLS • 30 DAYS'),
                if (_topTools.isEmpty) _empty('No verified tool usage yet.')
                else ..._topTools.map(_toolTile),
                const SizedBox(height: 20),
                _section('REWARD TRANSACTIONS'),
                if (_ledger.isEmpty) _empty('No reward transactions recorded yet.')
                else ..._ledger.map(_ledgerTile),
                const SizedBox(height: 20),
                _section('PAYSTACK CONNECTION'),
                _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Secure owner verification',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 7),
                  const Text('This check uses your current signed-in owner session automatically. Your access token is not displayed or copied.',
                    style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.5)),
                  const SizedBox(height: 12),
                  SizedBox(width: double.infinity, child: FilledButton.icon(
                    onPressed: _paystackChecking ? null : _verifyPaystackConnection,
                    icon: _paystackChecking
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.verified_user_outlined),
                    label: Text(_paystackChecking ? 'CHECKING PAYSTACK…' : 'VERIFY PAYSTACK CONNECTION'),
                    style: FilledButton.styleFrom(backgroundColor: _ownerRed, foregroundColor: Colors.white),
                  )),
                  if (_paystackStatus != null) ...[
                    const SizedBox(height: 10),
                    Text(_paystackStatus!, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ])),
                const SizedBox(height: 18),
                _section('WITHDRAWAL HISTORY'),
                _panel(const Text('Payout processing is not enabled yet. No payout provider has been approved or connected. Withdrawal requests must remain disabled until a legitimate provider is configured.',
                  style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.5))),
                if (_withdrawals.isEmpty) _empty('No withdrawal requests.')
                else ..._withdrawals.map(_withdrawalTile),
                const SizedBox(height: 20),
                _section('ADVERTISING REVENUE CONNECTION'),
                _panel(const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Google AdMob • Harmony Ads', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  SizedBox(height: 7),
                  Text('The app SDK is connected. Secure account-level revenue reporting still needs AdMob OAuth authorization. SDK paid events are estimates, not settled earnings.',
                    style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.5)),
                ])),
              ],
            )),
    );
  }

  Widget _section(String title, {Widget? trailing}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(children: [
      Expanded(child: Text(title, style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.1))),
      if (trailing != null) trailing,
    ]),
  );

  Widget _metric(String title, String value, IconData icon) => _panel(Column(
    crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Icon(icon, color: _ownerRed, size: 19),
      Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
      Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white54, fontSize: 10)),
    ],
  ), padding: const EdgeInsets.all(12));

  Widget _panel(Widget child, {EdgeInsets padding = const EdgeInsets.all(14)}) => Container(
    padding: padding,
    decoration: BoxDecoration(color: _ownerPanel, borderRadius: BorderRadius.circular(13),
      border: Border.all(color: _ownerBorder)),
    child: child,
  );

  Widget _ruleTile(Map<String, dynamic> rule) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(color: _ownerPanel, borderRadius: BorderRadius.circular(11),
      child: InkWell(onTap: () => _editRule(rule), borderRadius: BorderRadius.circular(11),
        child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text((rule['activity_name'] as String).replaceAll('_', ' ').toUpperCase(),
              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(rule['points_per_event'].toString() + ' points • max ' + rule['daily_limit'].toString() +
                '/day • ' + rule['cooldown_seconds'].toString() + 's cooldown',
              style: const TextStyle(color: Colors.white54, fontSize: 10)),
          ])),
          Icon(rule['enabled'] == true ? Icons.toggle_on : Icons.toggle_off,
            color: rule['enabled'] == true ? _ownerRed : Colors.white38, size: 25),
          const Icon(Icons.chevron_right, color: Colors.white38),
        ]))),
    ),
  );

  Widget _activityChart() {
    final counts = List<int>.filled(7, 0);
    final today = DateTime.now();
    for (final event in _events) {
      if (event['verification_status'] != 'verified') continue;
      final parsed = DateTime.tryParse(event['occurred_at']?.toString() ?? '');
      if (parsed == null) continue;
      final local = parsed.toLocal();
      final age = DateTime(today.year, today.month, today.day)
          .difference(DateTime(local.year, local.month, local.day)).inDays;
      if (age >= 0 && age < 7) counts[6 - age]++;
    }
    final maxValue = counts.fold<int>(1, (a, b) => a > b ? a : b);
    return _panel(Row(crossAxisAlignment: CrossAxisAlignment.end, children: List.generate(7, (index) {
      final day = today.subtract(Duration(days: 6 - index));
      final height = 80.0 * counts[index] / maxValue;
      return Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(counts[index].toString(), style: const TextStyle(color: Colors.white54, fontSize: 9)),
        const SizedBox(height: 5),
        Container(height: height.clamp(4.0, 80.0).toDouble(), width: 18,
          decoration: BoxDecoration(color: _ownerRed, borderRadius: BorderRadius.circular(5))),
        const SizedBox(height: 6),
        Text(['M','T','W','T','F','S','S'][day.weekday - 1],
          style: const TextStyle(color: Colors.white38, fontSize: 9)),
      ]));
    })));
  }

  Widget _designerTile(int rank, Map<String, dynamic> entry) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: _panel(Row(children: [
      Text(rank.toString().padLeft(2, '0'), style: const TextStyle(color: _ownerRed, fontWeight: FontWeight.w900)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(entry['designer_name']?.toString() ?? 'Designer',
          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
        Text(entry['verified_activities'].toString() + ' verified activities',
          style: const TextStyle(color: Colors.white54, fontSize: 10)),
      ])),
      Text(entry['completed_designs'].toString() + ' designs • ' + entry['exports'].toString() + ' exports',
        style: const TextStyle(color: Colors.white60, fontSize: 9)),
    ]), padding: const EdgeInsets.all(11)),
  );

  Widget _toolTile(Map<String, dynamic> entry) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: _panel(Row(children: [
      const Icon(Icons.build_circle_outlined, color: _ownerRed, size: 17),
      const SizedBox(width: 10),
      Expanded(child: Text(entry['tool_name']?.toString() ?? 'Tool',
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700))),
      Text(entry['usage_count'].toString() + ' uses',
        style: const TextStyle(color: Colors.white54, fontSize: 10)),
    ]), padding: const EdgeInsets.all(10)),
  );

  Widget _ledgerTile(Map<String, dynamic> entry) => _panel(Row(children: [
    const Icon(Icons.receipt_long_outlined, color: _ownerRed, size: 18),
    const SizedBox(width: 10),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(entry['description']?.toString() ?? 'Reward transaction',
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
      Text(entry['created_at']?.toString() ?? '', style: const TextStyle(color: Colors.white38, fontSize: 9)),
    ])),
    Text('+ ' + (entry['points_delta'] ?? 0).toString() + ' pts',
      style: const TextStyle(color: Color(0xFFE5B8B4), fontSize: 11, fontWeight: FontWeight.w800)),
  ]), padding: const EdgeInsets.all(11));

  Widget _withdrawalTile(Map<String, dynamic> entry) => Padding(
    padding: const EdgeInsets.only(top: 7),
    child: _panel(Row(children: [
      Expanded(child: Text('USD ' + entry['amount_usd'].toString() + ' • ' + entry['payout_destination_label'].toString(),
        style: const TextStyle(color: Colors.white70, fontSize: 11))),
      Text((entry['status'] ?? 'pending').toString().toUpperCase(),
        style: const TextStyle(color: Colors.white54, fontSize: 9, fontWeight: FontWeight.w800)),
    ]), padding: const EdgeInsets.all(11)),
  );

  Widget _empty(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Text(text, style: const TextStyle(color: Colors.white38, fontSize: 11)),
  );
}
