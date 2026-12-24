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
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _summary = {};
  Map<String, dynamic> _settings = {};
  List<Map<String, dynamic>> _rules = [];
  List<Map<String, dynamic>> _ledger = [];
  List<Map<String, dynamic>> _withdrawals = [];
  List<Map<String, dynamic>> _events = [];

  SupabaseClient get _client => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _load();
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
      final values = await Future.wait([
        _client.rpc('lumina_owner_dashboard_summary'),
        _client.from('lumina_owner_reward_settings').select().eq('singleton', true).single(),
        _client.from('lumina_owner_reward_rules').select().order('activity_name'),
        _client.from('lumina_owner_reward_ledger').select().order('created_at', ascending: false).limit(12),
        _client.from('lumina_owner_withdrawals').select().order('requested_at', ascending: false).limit(8),
        _client.from('lumina_activity_events').select('event_name,occurred_at,verification_status,points_awarded').gte('occurred_at', since).order('occurred_at'),
      ]);
      _summary = Map<String, dynamic>.from(values[0] as Map);
      _settings = Map<String, dynamic>.from(values[1] as Map);
      _rules = (values[2] as List).map((v) => Map<String, dynamic>.from(v as Map)).toList();
      _ledger = (values[3] as List).map((v) => Map<String, dynamic>.from(v as Map)).toList();
      _withdrawals = (values[4] as List).map((v) => Map<String, dynamic>.from(v as Map)).toList();
      _events = (values[5] as List).map((v) => Map<String, dynamic>.from(v as Map)).toList();
    } catch (error) {
      _error = error.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  double _number(String key) => (_summary[key] as num?)?.toDouble() ?? 0;
  String _money(String key) => '$ ${_number(key).toStringAsFixed(2)}';
  String _points(String key) => _number(key).toStringAsFixed(2).replaceAll(RegExp(r'\.00, '');

  Future<void> _editSettings() async {
    final rate = TextEditingController(text: '${_settings['usd_per_point'] ?? 1}');
    final allocation = TextEditingController(text: '${_settings['ad_revenue_allocation_percent'] ?? 20}');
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
    if (parsedRate == null || parsedRate <= 0 || parsedAllocation == null || parsedAllocation < 0 || parsedAllocation > 100) {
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
    } catch (error) { _message('Could not update settings: $error'); }
  }

  Future<void> _editRule(Map<String, dynamic> rule) async {
    final points = TextEditingController(text: '${rule['points_per_event']}');
    final daily = TextEditingController(text: '${rule['daily_limit']}');
    final cooldown = TextEditingController(text: '${rule['cooldown_seconds']}');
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
    if (result.values.take(3).any((v) => v == null) ||
        (result['points_per_event'] as num) < 0 ||
        (result['daily_limit'] as int) < 0 || (result['daily_limit'] as int) > 1000 ||
        (result['cooldown_seconds'] as int) < 0 || (result['cooldown_seconds'] as int) > 86400) {
      _message('Check the points, daily limit and cooldown values.');
      return;
    }
    try {
      await _client.from('lumina_owner_reward_rules').update({
        ...result, 'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('activity_name', rule['activity_name']);
      await _load();
      _message('Activity reward rule updated.');
    } catch (error) { _message('Could not update reward rule: $error'); }
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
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
                  ]),
                const SizedBox(height: 20),
                _section('OWNER REWARD WALLET', trailing: TextButton.icon(
                  onPressed: _editSettings, icon: const Icon(Icons.tune, size: 16), label: const Text('SETTINGS'))),
                GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: MediaQuery.sizeOf(context).width > 650 ? 3 : 2,
                  childAspectRatio: 1.7, crossAxisSpacing: 10, mainAxisSpacing: 10,
                  children: [
                    _metric('Lifetime activity points', _points('lifetime_activity_points'), Icons.stars_outlined),
                    _metric('Reward fund available', _money('available_fund_usd'), Icons.account_balance_wallet_outlined),
                    _metric('Withdrawn', _money('withdrawn_usd'), Icons.payments_outlined),
                    _metric('AdMob SDK estimate (USD)', _money('sdk_paid_event_estimate_usd'), Icons.receipt_long_outlined),
                    _metric('Estimated AdMob report', _money('estimated_ad_revenue_usd'), Icons.insights_outlined),
                    _metric('Finalized AdMob', _money('finalized_ad_revenue_usd'), Icons.fact_check_outlined),
                    _metric('Settled AdMob', _money('settled_ad_revenue_usd'), Icons.verified_user_outlined),
                  ]),
                const SizedBox(height: 8),
                _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('1 point = $${_settings['usd_per_point'] ?? 1} USD',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  Text('Reward-fund allocation: ${_settings['ad_revenue_allocation_percent'] ?? 20}% of verified settled AdMob revenue.',
                    style: const TextStyle(color: Colors.white60, fontSize: 11)),
                  const SizedBox(height: 8),
                  const Text('Activity points are not cash. Redeemable value is limited by settled funds actually available.',
                    style: TextStyle(color: Colors.white54, fontSize: 11)),
                ])),
                const SizedBox(height: 20),
                _section('ACTIVITY REWARD RULES'),
                ..._rules.map((rule) => _ruleTile(rule)),
                const SizedBox(height: 20),
                _section('LAST 7 DAYS • VERIFIED ACTIVITY'),
                _activityChart(),
                const SizedBox(height: 20),
                _section('REWARD TRANSACTIONS'),
                if (_ledger.isEmpty) _empty('No reward transactions recorded yet.')
                else ..._ledger.map((entry) => _ledgerTile(entry)),
                const SizedBox(height: 20),
                _section('WITHDRAWAL HISTORY'),
                _panel(const Text('Payout processing is not enabled yet. No payout provider has been approved or connected. Withdrawal requests must remain disabled until a legitimate provider is configured.',
                  style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.5))),
                if (_withdrawals.isEmpty) _empty('No withdrawal requests.')
                else ..._withdrawals.map((entry) => _withdrawalTile(entry)),
                const SizedBox(height: 20),
                _section('ADVERTISING REVENUE CONNECTION'),
                _panel(const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Google AdMob • Harmony Ads', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  SizedBox(height: 7),
                  Text('The app SDK is connected. Secure account-level revenue reporting still needs AdMob OAuth authorization. Estimated SDK callbacks are not treated as settled earnings.',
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
            Text('${rule['points_per_event']} points • max ${rule['daily_limit']}/day • ${rule['cooldown_seconds']}s cooldown',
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
      final age = DateTime(today.year, today.month, today.day).difference(DateTime(parsed.toLocal().year, parsed.toLocal().month, parsed.toLocal().day)).inDays;
      if (age >= 0 && age < 7) counts[6 - age]++;
    }
    final maxValue = counts.fold<int>(1, (a, b) => a > b ? a : b);
    return _panel(Row(crossAxisAlignment: CrossAxisAlignment.end, children: List.generate(7, (index) {
      final day = today.subtract(Duration(days: 6 - index));
      final height = 80.0 * counts[index] / maxValue;
      return Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('${counts[index]}', style: const TextStyle(color: Colors.white54, fontSize: 9)),
        const SizedBox(height: 5),
        Container(height: height.clamp(4, 80).toDouble(), width: 18,
          decoration: BoxDecoration(color: _ownerRed, borderRadius: BorderRadius.circular(5))),
        const SizedBox(height: 6),
        Text(['M','T','W','T','F','S','S'][day.weekday - 1],
          style: const TextStyle(color: Colors.white38, fontSize: 9)),
      ]));
    })));
  }

  Widget _ledgerTile(Map<String, dynamic> entry) => _panel(Row(children: [
    const Icon(Icons.receipt_long_outlined, color: _ownerRed, size: 18),
    const SizedBox(width: 10),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(entry['description']?.toString() ?? 'Reward transaction',
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
      Text(entry['created_at']?.toString() ?? '', style: const TextStyle(color: Colors.white38, fontSize: 9)),
    ])),
    Text('+ ${entry['points_delta'] ?? 0} pts',
      style: const TextStyle(color: Color(0xFFE5B8B4), fontSize: 11, fontWeight: FontWeight.w800)),
  ]), padding: const EdgeInsets.all(11));

  Widget _withdrawalTile(Map<String, dynamic> entry) => Padding(
    padding: const EdgeInsets.only(top: 7),
    child: _panel(Row(children: [
      Expanded(child: Text('$${entry['amount_usd']} • ${entry['payout_destination_label']}',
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
), '');

  Future<void> _editSettings() async {
    final rate = TextEditingController(text: '${_settings['usd_per_point'] ?? 1}');
    final allocation = TextEditingController(text: '${_settings['ad_revenue_allocation_percent'] ?? 20}');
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
    if (parsedRate == null || parsedRate <= 0 || parsedAllocation == null || parsedAllocation < 0 || parsedAllocation > 100) {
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
    } catch (error) { _message('Could not update settings: $error'); }
  }

  Future<void> _editRule(Map<String, dynamic> rule) async {
    final points = TextEditingController(text: '${rule['points_per_event']}');
    final daily = TextEditingController(text: '${rule['daily_limit']}');
    final cooldown = TextEditingController(text: '${rule['cooldown_seconds']}');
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
    if (result.values.take(3).any((v) => v == null) ||
        (result['points_per_event'] as num) < 0 ||
        (result['daily_limit'] as int) < 0 || (result['daily_limit'] as int) > 1000 ||
        (result['cooldown_seconds'] as int) < 0 || (result['cooldown_seconds'] as int) > 86400) {
      _message('Check the points, daily limit and cooldown values.');
      return;
    }
    try {
      await _client.from('lumina_owner_reward_rules').update({
        ...result, 'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('activity_name', rule['activity_name']);
      await _load();
      _message('Activity reward rule updated.');
    } catch (error) { _message('Could not update reward rule: $error'); }
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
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
                  ]),
                const SizedBox(height: 20),
                _section('OWNER REWARD WALLET', trailing: TextButton.icon(
                  onPressed: _editSettings, icon: const Icon(Icons.tune, size: 16), label: const Text('SETTINGS'))),
                GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: MediaQuery.sizeOf(context).width > 650 ? 3 : 2,
                  childAspectRatio: 1.7, crossAxisSpacing: 10, mainAxisSpacing: 10,
                  children: [
                    _metric('Lifetime activity points', _points('lifetime_activity_points'), Icons.stars_outlined),
                    _metric('Reward fund available', _money('available_fund_usd'), Icons.account_balance_wallet_outlined),
                    _metric('Withdrawn', _money('withdrawn_usd'), Icons.payments_outlined),
                    _metric('Estimated AdMob', _money('estimated_ad_revenue_usd'), Icons.insights_outlined),
                    _metric('Finalized AdMob', _money('finalized_ad_revenue_usd'), Icons.fact_check_outlined),
                    _metric('Settled AdMob', _money('settled_ad_revenue_usd'), Icons.verified_user_outlined),
                  ]),
                const SizedBox(height: 8),
                _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('1 point = $${_settings['usd_per_point'] ?? 1} USD',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  Text('Reward-fund allocation: ${_settings['ad_revenue_allocation_percent'] ?? 20}% of verified settled AdMob revenue.',
                    style: const TextStyle(color: Colors.white60, fontSize: 11)),
                  const SizedBox(height: 8),
                  const Text('Activity points are not cash. Redeemable value is limited by settled funds actually available.',
                    style: TextStyle(color: Colors.white54, fontSize: 11)),
                ])),
                const SizedBox(height: 20),
                _section('ACTIVITY REWARD RULES'),
                ..._rules.map((rule) => _ruleTile(rule)),
                const SizedBox(height: 20),
                _section('LAST 7 DAYS • VERIFIED ACTIVITY'),
                _activityChart(),
                const SizedBox(height: 20),
                _section('REWARD TRANSACTIONS'),
                if (_ledger.isEmpty) _empty('No reward transactions recorded yet.')
                else ..._ledger.map((entry) => _ledgerTile(entry)),
                const SizedBox(height: 20),
                _section('WITHDRAWAL HISTORY'),
                _panel(const Text('Payout processing is not enabled yet. No payout provider has been approved or connected. Withdrawal requests must remain disabled until a legitimate provider is configured.',
                  style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.5))),
                if (_withdrawals.isEmpty) _empty('No withdrawal requests.')
                else ..._withdrawals.map((entry) => _withdrawalTile(entry)),
                const SizedBox(height: 20),
                _section('ADVERTISING REVENUE CONNECTION'),
                _panel(const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Google AdMob • Harmony Ads', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  SizedBox(height: 7),
                  Text('The app SDK is connected. Secure account-level revenue reporting still needs AdMob OAuth authorization. Estimated SDK callbacks are not treated as settled earnings.',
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
            Text('${rule['points_per_event']} points • max ${rule['daily_limit']}/day • ${rule['cooldown_seconds']}s cooldown',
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
      final age = DateTime(today.year, today.month, today.day).difference(DateTime(parsed.toLocal().year, parsed.toLocal().month, parsed.toLocal().day)).inDays;
      if (age >= 0 && age < 7) counts[6 - age]++;
    }
    final maxValue = counts.fold<int>(1, (a, b) => a > b ? a : b);
    return _panel(Row(crossAxisAlignment: CrossAxisAlignment.end, children: List.generate(7, (index) {
      final day = today.subtract(Duration(days: 6 - index));
      final height = 80.0 * counts[index] / maxValue;
      return Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('${counts[index]}', style: const TextStyle(color: Colors.white54, fontSize: 9)),
        const SizedBox(height: 5),
        Container(height: height.clamp(4, 80), width: 18,
          decoration: BoxDecoration(color: _ownerRed, borderRadius: BorderRadius.circular(5))),
        const SizedBox(height: 6),
        Text(['M','T','W','T','F','S','S'][day.weekday - 1],
          style: const TextStyle(color: Colors.white38, fontSize: 9)),
      ]));
    })));
  }

  Widget _ledgerTile(Map<String, dynamic> entry) => _panel(Row(children: [
    const Icon(Icons.receipt_long_outlined, color: _ownerRed, size: 18),
    const SizedBox(width: 10),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(entry['description']?.toString() ?? 'Reward transaction',
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
      Text(entry['created_at']?.toString() ?? '', style: const TextStyle(color: Colors.white38, fontSize: 9)),
    ])),
    Text('+ ${entry['points_delta'] ?? 0} pts',
      style: const TextStyle(color: Color(0xFFE5B8B4), fontSize: 11, fontWeight: FontWeight.w800)),
  ]), padding: const EdgeInsets.all(11));

  Widget _withdrawalTile(Map<String, dynamic> entry) => Padding(
    padding: const EdgeInsets.only(top: 7),
    child: _panel(Row(children: [
      Expanded(child: Text('$${entry['amount_usd']} • ${entry['payout_destination_label']}',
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
