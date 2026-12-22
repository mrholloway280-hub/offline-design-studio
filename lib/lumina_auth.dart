import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _accent = Color(0xFFE34B55);
const _bg = Color(0xFF101012);
const _panel = Color(0xFF191719);

class LuminaAuthGate extends StatefulWidget {
  const LuminaAuthGate({super.key, required this.child});
  final Widget child;
  @override
  State<LuminaAuthGate> createState() => _LuminaAuthGateState();
}
class _LuminaAuthGateState extends State<LuminaAuthGate> {
  StreamSubscription<AuthState>? _sub;
  Session? _session;
  bool _offline = false;
  @override
  void initState() {
    super.initState();
    _session = Supabase.instance.client.auth.currentSession;
    _sub = Supabase.instance.client.auth.onAuthStateChange.listen((s) {
      if (mounted) setState(() => _session = s.session);
    });
  }
  @override
  void dispose() { _sub?.cancel(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    if (_offline) return widget.child;
    if (_session != null) return LuminaAccountHome(child: widget.child);
    return Scaffold(backgroundColor: _bg, body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(26), children: [
        const Icon(Icons.auto_awesome, color: _accent, size: 44),
        const SizedBox(height: 18),
        const Text('LUMINA PIXEL', textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: 2)),
        const SizedBox(height: 8),
        const Text('Create Without Limits.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
        const SizedBox(height: 32),
        const _LuminaAuthForm(),
        TextButton(onPressed: () => setState(() => _offline = true),
          child: const Text('Continue offline without an account', style: TextStyle(color: Colors.white70))),
        const Text('Your designs remain available offline. Sign in for online account features.',
          textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 11)),
      ]),
    ))));
  }
}

class _LuminaAuthForm extends StatefulWidget {
  const _LuminaAuthForm();
  @override
  State<_LuminaAuthForm> createState() => _LuminaAuthFormState();
}
class _LuminaAuthFormState extends State<_LuminaAuthForm> {
  final _key = GlobalKey<FormState>();
  final _name = TextEditingController(), _email = TextEditingController(), _password = TextEditingController();
  bool _signup = false, _busy = false, _obscure = true;
  @override
  void dispose() { _name.dispose(); _email.dispose(); _password.dispose(); super.dispose(); }
  void _message(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<void> _submit() async {
    if (!_key.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final auth = Supabase.instance.client.auth;
      if (_signup) {
        final result = await auth.signUp(email: _email.text.trim(), password: _password.text,
          data: {'display_name': _name.text.trim()});
        if (mounted && result.session == null) _message('Check your email to confirm your LUMINA PIXEL account.');
      } else {
        await auth.signInWithPassword(email: _email.text.trim(), password: _password.text);
      }
    } on AuthException catch (e) {
      if (mounted) _message(e.message);
    } catch (_) {
      if (mounted) _message('Connection failed. Check your internet and try again.');
    } finally { if (mounted) setState(() => _busy = false); }
  }
  Future<void> _reset() async {
    final email = _email.text.trim();
    if (!email.contains('@')) { _message('Enter your account email first.'); return; }
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(email);
      if (mounted) _message('If the account exists, a password reset email has been sent.');
    } on AuthException catch (e) { if (mounted) _message(e.message); }
  }
  InputDecoration _dec(String label) => InputDecoration(labelText: label,
    labelStyle: const TextStyle(color: Colors.white60), filled: true, fillColor: _bg,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFF49363A))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _accent)));
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFF38272A))),
    child: Form(key: _key, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(_signup ? 'Create your account' : 'Welcome back',
        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
      const SizedBox(height: 18),
      if (_signup) ...[
        TextFormField(controller: _name, decoration: _dec('Display name'),
          validator: (v) => v == null || v.trim().isEmpty ? 'Enter your name' : null),
        const SizedBox(height: 12),
      ],
      TextFormField(controller: _email, decoration: _dec('Email address'),
        keyboardType: TextInputType.emailAddress,
        validator: (v) => v == null || !v.contains('@') ? 'Enter a valid email' : null),
      const SizedBox(height: 12),
      TextFormField(controller: _password, obscureText: _obscure,
        decoration: _dec('Password').copyWith(suffixIcon: IconButton(
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility))),
        validator: (v) => v == null || v.length < 8 ? 'Use at least 8 characters' : null),
      if (!_signup) Align(alignment: Alignment.centerRight,
        child: TextButton(onPressed: _reset, child: const Text('Forgot password?', style: TextStyle(color: _accent)))),
      const SizedBox(height: 12),
      FilledButton(onPressed: _busy ? null : _submit,
        style: FilledButton.styleFrom(backgroundColor: _accent, padding: const EdgeInsets.symmetric(vertical: 15)),
        child: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : Text(_signup ? 'Create account' : 'Sign in')),
      TextButton(onPressed: _busy ? null : () => setState(() => _signup = !_signup),
        child: Text(_signup ? 'Already registered? Sign in' : 'New here? Create account',
          style: const TextStyle(color: Colors.white70))),
    ])),
  );
}

class LuminaOwnerDashboard extends StatefulWidget {
  const LuminaOwnerDashboard({super.key});
  @override
  State<LuminaOwnerDashboard> createState() => _LuminaOwnerDashboardState();
}
class _LuminaOwnerDashboardState extends State<LuminaOwnerDashboard> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _profiles = [], _events = [];
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final db = Supabase.instance.client;
      final p = await db.from('lumina_profiles')
        .select('user_id,display_name,email,created_at,analytics_consent').order('created_at', ascending: false);
      final e = await db.from('lumina_usage_events')
        .select('id,event_name,platform,occurred_at').order('occurred_at', ascending: false).limit(100);
      if (!mounted) return;
      setState(() { _profiles = List<Map<String,dynamic>>.from(p); _events = List<Map<String,dynamic>>.from(e); _loading = false; });
    } catch (_) {
      if (!mounted) return;
      setState(() { _error = 'Owner access is not active yet. Verify your email and sign in again.'; _loading = false; });
    }
  }
  @override
  Widget build(BuildContext context) {
    final counts = <String,int>{};
    for (final event in _events) {
      final name = event['event_name'] as String? ?? 'unknown';
      counts[name] = (counts[name] ?? 0) + 1;
    }
    return Scaffold(backgroundColor: _bg,
      appBar: AppBar(title: const Text('LUMINA PIXEL • OWNER'), backgroundColor: _panel,
        actions: [IconButton(onPressed: () { setState(() { _loading = true; _error = null; }); _load(); }, icon: const Icon(Icons.refresh))]),
      body: _loading ? const Center(child: CircularProgressIndicator())
        : _error != null ? Center(child: Text(_error!, textAlign: TextAlign.center))
        : RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.all(18), children: [
          _metric('Registered accounts', _profiles.length),
          _metric('Recent usage events', _events.length),
          const SizedBox(height: 18),
          const Text('REGISTRATION REPORT', style: TextStyle(color: _accent, fontWeight: FontWeight.w800)),
          for (final profile in _profiles) Card(color: _panel, child: ListTile(
            title: Text((profile['display_name'] as String?)?.isNotEmpty == true
              ? profile['display_name'] as String : profile['email'] as String? ?? 'Account'),
            subtitle: Text((profile['email'] ?? '').toString() + '\nJoined: ' + (profile['created_at'] ?? '').toString()),
            trailing: Icon(profile['analytics_consent'] == true ? Icons.analytics : Icons.analytics_outlined, color: _accent))),
          const SizedBox(height: 18),
          const Text('USAGE SUMMARY', style: TextStyle(color: _accent, fontWeight: FontWeight.w800)),
          for (final entry in counts.entries)
            ListTile(title: Text(entry.key), trailing: Text(entry.value.toString())),
        ])));
  }
  Widget _metric(String label, int value) => Card(color: _panel,
    child: Padding(padding: const EdgeInsets.all(18), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [Text(label), Text(value.toString(), style: const TextStyle(color: _accent, fontSize: 22, fontWeight: FontWeight.w900))])));
}



Future<void> luminaRecordUsage(String eventName) async {
  try {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;
    final profile = await client.from('lumina_profiles')
      .select('analytics_consent').eq('user_id', user.id).maybeSingle();
    if (profile?['analytics_consent'] != true) return;
    await client.from('lumina_usage_events').insert({
      'user_id': user.id,
      'event_name': eventName,
      'platform': 'unknown',
      'app_version': '0.1.0',
    });
  } catch (_) {
    // Analytics must never interrupt the editor or account experience.
  }
}

class LuminaAccountHome extends StatefulWidget {
  const LuminaAccountHome({super.key, required this.child});
  final Widget child;
  @override
  State<LuminaAccountHome> createState() => _LuminaAccountHomeState();
}
class _LuminaAccountHomeState extends State<LuminaAccountHome> {
  bool? _analyticsConsent;
  bool _savingConsent = false;
  @override
  void initState() {
    super.initState();
    _loadConsent();
  }
  Future<void> _loadConsent() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;
      final row = await Supabase.instance.client.from('lumina_profiles')
        .select('analytics_consent').eq('user_id', user.id).maybeSingle();
      if (mounted) setState(() => _analyticsConsent = row?['analytics_consent'] == true);
    } catch (_) {}
  }
  Future<void> _setConsent(bool value) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    setState(() => _savingConsent = true);
    try {
      await Supabase.instance.client.from('lumina_profiles').update({
        'analytics_consent': value,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('user_id', user.id);
      if (mounted) setState(() => _analyticsConsent = value);
      if (value) await luminaRecordUsage('app_opened');
    } on PostgrestException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _savingConsent = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final owner = user?.appMetadata['lumina_role'] == 'owner';
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(title: const Text('LUMINA PIXEL ACCOUNT'), backgroundColor: _panel),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        ListTile(leading: const Icon(Icons.account_circle, color: _accent, size: 34),
          title: Text(user?.email ?? 'Signed in'),
          subtitle: Text(owner ? 'Owner account' : 'Registered account')),
        SwitchListTile(
          value: _analyticsConsent ?? false,
          onChanged: _savingConsent ? null : _setConsent,
          activeColor: _accent,
          title: const Text('Share anonymous usage statistics'),
          subtitle: const Text('Optional. Helps improve app usage reports. No design content is collected.'),
        ),
        if (_analyticsConsent == null)
          const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator()),
        if (owner) ListTile(
          leading: const Icon(Icons.admin_panel_settings, color: _accent),
          title: const Text('Administrator dashboard'),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => const LuminaOwnerDashboard())),
        ),
        ListTile(leading: const Icon(Icons.brush, color: _accent),
          title: const Text('Open design studio'),
          onTap: () async {
            await luminaRecordUsage('app_opened');
            if (context.mounted) {
              Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => widget.child));
            }
          }),
        ListTile(leading: const Icon(Icons.logout, color: _accent),
          title: const Text('Sign out'),
          onTap: () => Supabase.instance.client.auth.signOut()),
      ]),
    );
  }
}
