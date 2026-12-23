import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'lumina_onboarding.dart';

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
    if (_session != null) return LuminaOnboardingFlow(child: widget.child);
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
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _verificationCode = TextEditingController();
  bool _signup = false, _busy = false, _obscure = true, _obscureConfirm = true;
  bool _termsAccepted = false, _awaitingVerification = false;

  static const _googleOAuthEnabled = bool.fromEnvironment('LUMINA_GOOGLE_OAUTH');
  static const _appleOAuthEnabled = bool.fromEnvironment('LUMINA_APPLE_OAUTH');

  @override
  void dispose() {
    _name.dispose(); _email.dispose(); _password.dispose(); _confirm.dispose(); _verificationCode.dispose();
    super.dispose();
  }

  void _message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  int get _passwordScore {
    final value = _password.text;
    var score = 0;
    if (value.length >= 8) score++;
    if (value.length >= 12) score++;
    if (RegExp(r'[A-Z]').hasMatch(value) && RegExp(r'[a-z]').hasMatch(value)) score++;
    if (RegExp(r'[0-9]').hasMatch(value)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(value)) score++;
    return score;
  }

  String get _passwordStrength => _passwordScore <= 1 ? 'Weak' :
      _passwordScore <= 3 ? 'Fair' : 'Strong';

  Future<void> _submit() async {
    if (!_key.currentState!.validate()) return;
    if (_signup && !_termsAccepted) {
      _message('Please accept the Terms of Service and Privacy Policy to continue.');
      return;
    }
    setState(() => _busy = true);
    try {
      final auth = Supabase.instance.client.auth;
      if (_signup) {
        final result = await auth.signUp(
          email: _email.text.trim(),
          password: _password.text,
          data: {
            'display_name': _name.text.trim(),
            'terms_accepted_at': DateTime.now().toUtc().toIso8601String(),
            'terms_version': '1.0',
            'privacy_version': '1.0',
          },
        );
        if (mounted && result.session == null) {
          setState(() => _awaitingVerification = true);
          _message('A 6-digit verification code has been sent to your Gmail address. Enter it below to activate your account.');
        } else if (mounted) {
          _message('Account created. Let’s complete your Lumina Pixel profile.');
        }
      } else {
        await auth.signInWithPassword(email: _email.text.trim(), password: _password.text);
      }
    } on AuthException catch (e) {
      if (mounted) _message(e.message);
    } catch (_) {
      if (mounted) _message('Connection failed. Check your internet and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifySignupCode() async {
    final email = _email.text.trim();
    final token = _verificationCode.text.trim();
    if (!RegExp(r'^\\d{6}
    } on AuthException catch (e) {
      if (mounted) _message(e.message);
    }
  }

  Future<void> _showPolicy(String title, String body) async {
    await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      backgroundColor: _panel,
      title: Text(title),
      content: SingleChildScrollView(child: Text(body, style: const TextStyle(color: Colors.white70, height: 1.5))),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close'))],
    ));
  }

  Future<void> _reset() async {
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      _message('Enter your account email first.');
      return;
    }
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(email);
      if (mounted) _message('If the account exists, a password reset email has been sent.');
    } on AuthException catch (e) {
      if (mounted) _message(e.message);
    }
  }

  Future<void> _oauth(OAuthProvider provider) async {
    setState(() => _busy = true);
    try {
      await Supabase.instance.client.auth.signInWithOAuth(
        provider,
        redirectTo: 'io.supabase.lumina-pixel://login-callback/',
      );
    } on AuthException catch (e) {
      if (mounted) _message(e.message);
    } catch (_) {
      if (mounted) _message('This sign-in provider is not available on this installation.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _dec(String label) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: Colors.white60),
    filled: true, fillColor: _bg,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFF49363A))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _accent)),
  );

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFF38272A))),
    child: Form(key: _key, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(_signup ? 'Create your account' : 'Welcome back',
        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      Text(_signup ? 'Your creative journey starts here.' : 'Sign in to continue creating.',
        style: const TextStyle(color: Colors.white54, fontSize: 12)),
      const SizedBox(height: 20),
      if (_signup) ...[
        TextFormField(controller: _name, textCapitalization: TextCapitalization.words,
          decoration: _dec('Full name'),
          validator: (v) => v == null || v.trim().length < 2 ? 'Enter your full name' : null),
        const SizedBox(height: 12),
      ],
      TextFormField(controller: _email, keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email], decoration: _dec('Email address'),
        validator: (v) => v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())
          ? 'Enter a valid email address' : null),
      const SizedBox(height: 12),
      TextFormField(controller: _password, obscureText: _obscure,
        autofillHints: [_signup ? AutofillHints.newPassword : AutofillHints.password],
        onChanged: (_) => setState(() {}),
        decoration: _dec('Password').copyWith(suffixIcon: IconButton(
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility))),
        validator: (v) => v == null || v.length < 8 ? 'Use at least 8 characters' : null),
      if (_signup) ...[
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(
            minHeight: 4, value: _passwordScore / 5,
            backgroundColor: const Color(0xFF40383A),
            valueColor: AlwaysStoppedAnimation<Color>(_passwordScore <= 1 ? Colors.redAccent :
              _passwordScore <= 3 ? Colors.orangeAccent : Colors.greenAccent)))),
          const SizedBox(width: 10),
          Text(_passwordStrength, style: const TextStyle(color: Colors.white60, fontSize: 10)),
        ]),
        const SizedBox(height: 12),
        TextFormField(controller: _confirm, obscureText: _obscureConfirm,
          decoration: _dec('Confirm password').copyWith(suffixIcon: IconButton(
            onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
            icon: Icon(_obscureConfirm ? Icons.visibility_off : Icons.visibility))),
          validator: (v) => v != _password.text ? 'Passwords do not match' : null),
        const SizedBox(height: 10),
        CheckboxListTile(
          value: _termsAccepted, onChanged: _busy ? null : (v) => setState(() => _termsAccepted = v ?? false),
          dense: true, contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading,
          activeColor: _accent,
          title: const Text('I agree to the Terms of Service and Privacy Policy.',
            style: TextStyle(color: Colors.white70, fontSize: 11)),
        ),
        Wrap(alignment: WrapAlignment.center, children: [
          TextButton(onPressed: () => _showPolicy('Terms of Service',
            'Use LUMINA PIXEL lawfully and respectfully. You are responsible for the content you create and upload. Keep your account credentials private. We may suspend access for abuse, unlawful activity or security risks. Your designs remain yours.'),
            child: const Text('Read Terms of Service', style: TextStyle(color: _accent, fontSize: 10))),
          TextButton(onPressed: () => _showPolicy('Privacy Policy',
            'LUMINA PIXEL uses your account details and onboarding choices to provide your creative workspace. Profile data is stored securely in your account. Profile images are kept in private storage. Usage analytics are optional and controlled separately in account settings. We do not collect the content of your designs for usage analytics.'),
            child: const Text('Read Privacy Policy', style: TextStyle(color: _accent, fontSize: 10))),
        ]),
      ],
      if (_awaitingVerification && _signup) ...[
        const SizedBox(height: 10),
        Container(padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: _bg, borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF49363A))),
          child: Column(children: [
            const Text('Enter the 6-digit code sent to your Gmail address.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 11)),
            const SizedBox(height: 12),
            TextFormField(
              controller: _verificationCode,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              autofillHints: const [AutofillHints.oneTimeCode],
              decoration: _dec('6-digit verification code').copyWith(counterText: ''),
              validator: (v) => v == null || !RegExp(r'^\\d{6}
          ])),
      ],
      if (!_signup) Align(alignment: Alignment.centerRight,
        child: TextButton(onPressed: _busy ? null : _reset,
          child: const Text('Forgot password?', style: TextStyle(color: _accent)))),
      const SizedBox(height: 12),
      if (!_awaitingVerification) FilledButton(onPressed: _busy ? null : _submit,
        style: FilledButton.styleFrom(backgroundColor: _accent, foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16)),
        child: _busy ? const SizedBox(width: 18, height: 18,
          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          : Text(_signup ? 'CREATE ACCOUNT' : 'SIGN IN')), 
      if (_googleOAuthEnabled || _appleOAuthEnabled) ...[
        const SizedBox(height: 14),
        const Row(children: [Expanded(child: Divider(color: Color(0xFF49363A))),
          Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('OR CONTINUE WITH', style: TextStyle(color: Colors.white38, fontSize: 9))),
          Expanded(child: Divider(color: Color(0xFF49363A)))]),
        const SizedBox(height: 10),
        if (_googleOAuthEnabled) OutlinedButton.icon(
          onPressed: _busy ? null : () => _oauth(OAuthProvider.google),
          icon: const Icon(Icons.g_mobiledata), label: const Text('Continue with Google')),
        if (_appleOAuthEnabled) OutlinedButton.icon(
          onPressed: _busy ? null : () => _oauth(OAuthProvider.apple),
          icon: const Icon(Icons.apple), label: const Text('Continue with Apple')),
      ],
      TextButton(onPressed: _busy ? null : () => setState(() {
        _signup = !_signup; _key.currentState?.reset(); _termsAccepted = false; _awaitingVerification = false;
      }), child: Text(_signup ? 'Already registered? Sign in' : 'New here? Create account',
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
        .select('user_id,display_name,email,created_at,analytics_consent,creative_role,experience_level,creative_interests,username,country,workspace_name,onboarding_completed').order('created_at', ascending: false);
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
            subtitle: Text(
              (profile['email'] ?? '').toString() +
              '\nUsername: @' + (profile['username'] ?? 'Not set').toString() +
              ' • Country: ' + (profile['country'] ?? 'Not set').toString() +
              '\nRole: ' + (profile['creative_role'] ?? 'Not provided').toString() +
              ' • ' + (profile['experience_level'] ?? 'Experience not set').toString() +
              '\nInterests: ' + ((profile['creative_interests'] as List?)?.join(', ') ?? 'Not provided') +
              '\nWorkspace: ' + (profile['workspace_name'] ?? 'Not configured').toString() +
              ' • Onboarding: ' + (profile['onboarding_completed'] == true ? 'Complete' : 'Incomplete') +
              '\nJoined: ' + (profile['created_at'] ?? '').toString(),
            ),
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
  const LuminaAccountHome({super.key, required this.child, this.returnToPrevious = false});
  final Widget child;
  final bool returnToPrevious;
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
            if (!context.mounted) return;
            if (widget.returnToPrevious) {
              Navigator.of(context).pop();
            } else {
              Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => widget.child));
            }
          }),
        ListTile(leading: const Icon(Icons.logout, color: _accent),
          title: const Text('Sign out'),
          onTap: () async {
            await Supabase.instance.client.auth.signOut();
            if (widget.returnToPrevious && context.mounted) Navigator.of(context).pop();
          }),
      ]),
    );
  }
}
).hasMatch(token)) {
      _message('Enter the 6-digit verification code.');
      return;
    }
    setState(() => _busy = true);
    try {
      await Supabase.instance.client.auth.verifyOTP(
        type: OtpType.signup,
        email: email,
        token: token,
      );
      if (mounted) {
        setState(() { _awaitingVerification = false; _verificationCode.clear(); });
        _message('Email verified. Your LUMINA PIXEL account is now active.');
      }
    } on AuthException catch (e) {
      if (mounted) _message(e.message);
    } catch (_) {
      if (mounted) _message('Could not verify the code. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resendVerification() async {
    final email = _email.text.trim();
    try {
      await Supabase.instance.client.auth.resend(type: OtpType.signup, email: email);
      if (mounted) _message('A new 6-digit verification code has been sent if the address is eligible.');
    } on AuthException catch (e) {
      if (mounted) _message(e.message);
    }
  }

  Future<void> _showPolicy(String title, String body) async {
    await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      backgroundColor: _panel,
      title: Text(title),
      content: SingleChildScrollView(child: Text(body, style: const TextStyle(color: Colors.white70, height: 1.5))),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close'))],
    ));
  }

  Future<void> _reset() async {
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      _message('Enter your account email first.');
      return;
    }
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(email);
      if (mounted) _message('If the account exists, a password reset email has been sent.');
    } on AuthException catch (e) {
      if (mounted) _message(e.message);
    }
  }

  Future<void> _oauth(OAuthProvider provider) async {
    setState(() => _busy = true);
    try {
      await Supabase.instance.client.auth.signInWithOAuth(
        provider,
        redirectTo: 'io.supabase.lumina-pixel://login-callback/',
      );
    } on AuthException catch (e) {
      if (mounted) _message(e.message);
    } catch (_) {
      if (mounted) _message('This sign-in provider is not available on this installation.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _dec(String label) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: Colors.white60),
    filled: true, fillColor: _bg,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFF49363A))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _accent)),
  );

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFF38272A))),
    child: Form(key: _key, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(_signup ? 'Create your account' : 'Welcome back',
        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      Text(_signup ? 'Your creative journey starts here.' : 'Sign in to continue creating.',
        style: const TextStyle(color: Colors.white54, fontSize: 12)),
      const SizedBox(height: 20),
      if (_signup) ...[
        TextFormField(controller: _name, textCapitalization: TextCapitalization.words,
          decoration: _dec('Full name'),
          validator: (v) => v == null || v.trim().length < 2 ? 'Enter your full name' : null),
        const SizedBox(height: 12),
      ],
      TextFormField(controller: _email, keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email], decoration: _dec('Email address'),
        validator: (v) => v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())
          ? 'Enter a valid email address' : null),
      const SizedBox(height: 12),
      TextFormField(controller: _password, obscureText: _obscure,
        autofillHints: [_signup ? AutofillHints.newPassword : AutofillHints.password],
        onChanged: (_) => setState(() {}),
        decoration: _dec('Password').copyWith(suffixIcon: IconButton(
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility))),
        validator: (v) => v == null || v.length < 8 ? 'Use at least 8 characters' : null),
      if (_signup) ...[
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(
            minHeight: 4, value: _passwordScore / 5,
            backgroundColor: const Color(0xFF40383A),
            valueColor: AlwaysStoppedAnimation<Color>(_passwordScore <= 1 ? Colors.redAccent :
              _passwordScore <= 3 ? Colors.orangeAccent : Colors.greenAccent)))),
          const SizedBox(width: 10),
          Text(_passwordStrength, style: const TextStyle(color: Colors.white60, fontSize: 10)),
        ]),
        const SizedBox(height: 12),
        TextFormField(controller: _confirm, obscureText: _obscureConfirm,
          decoration: _dec('Confirm password').copyWith(suffixIcon: IconButton(
            onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
            icon: Icon(_obscureConfirm ? Icons.visibility_off : Icons.visibility))),
          validator: (v) => v != _password.text ? 'Passwords do not match' : null),
        const SizedBox(height: 10),
        CheckboxListTile(
          value: _termsAccepted, onChanged: _busy ? null : (v) => setState(() => _termsAccepted = v ?? false),
          dense: true, contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading,
          activeColor: _accent,
          title: const Text('I agree to the Terms of Service and Privacy Policy.',
            style: TextStyle(color: Colors.white70, fontSize: 11)),
        ),
        Wrap(alignment: WrapAlignment.center, children: [
          TextButton(onPressed: () => _showPolicy('Terms of Service',
            'Use LUMINA PIXEL lawfully and respectfully. You are responsible for the content you create and upload. Keep your account credentials private. We may suspend access for abuse, unlawful activity or security risks. Your designs remain yours.'),
            child: const Text('Read Terms of Service', style: TextStyle(color: _accent, fontSize: 10))),
          TextButton(onPressed: () => _showPolicy('Privacy Policy',
            'LUMINA PIXEL uses your account details and onboarding choices to provide your creative workspace. Profile data is stored securely in your account. Profile images are kept in private storage. Usage analytics are optional and controlled separately in account settings. We do not collect the content of your designs for usage analytics.'),
            child: const Text('Read Privacy Policy', style: TextStyle(color: _accent, fontSize: 10))),
        ]),
      ],
      if (_awaitingVerification && _signup) ...[
        const SizedBox(height: 10),
        Container(padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: _bg, borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF49363A))),
          child: Column(children: [
            const Text('Verify your email address to activate your account.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 11)),
            TextButton(onPressed: _busy ? null : _resendVerification,
              child: const Text('Resend verification email', style: TextStyle(color: _accent))),
          ])),
      ],
      if (!_signup) Align(alignment: Alignment.centerRight,
        child: TextButton(onPressed: _busy ? null : _reset,
          child: const Text('Forgot password?', style: TextStyle(color: _accent)))),
      const SizedBox(height: 12),
      FilledButton(onPressed: _busy ? null : _submit,
        style: FilledButton.styleFrom(backgroundColor: _accent, foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16)),
        child: _busy ? const SizedBox(width: 18, height: 18,
          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          : Text(_signup ? 'CREATE ACCOUNT' : 'SIGN IN')),
      if (_googleOAuthEnabled || _appleOAuthEnabled) ...[
        const SizedBox(height: 14),
        const Row(children: [Expanded(child: Divider(color: Color(0xFF49363A))),
          Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('OR CONTINUE WITH', style: TextStyle(color: Colors.white38, fontSize: 9))),
          Expanded(child: Divider(color: Color(0xFF49363A)))]),
        const SizedBox(height: 10),
        if (_googleOAuthEnabled) OutlinedButton.icon(
          onPressed: _busy ? null : () => _oauth(OAuthProvider.google),
          icon: const Icon(Icons.g_mobiledata), label: const Text('Continue with Google')),
        if (_appleOAuthEnabled) OutlinedButton.icon(
          onPressed: _busy ? null : () => _oauth(OAuthProvider.apple),
          icon: const Icon(Icons.apple), label: const Text('Continue with Apple')),
      ],
      TextButton(onPressed: _busy ? null : () => setState(() {
        _signup = !_signup; _key.currentState?.reset(); _termsAccepted = false; _awaitingVerification = false;
      }), child: Text(_signup ? 'Already registered? Sign in' : 'New here? Create account',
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
        .select('user_id,display_name,email,created_at,analytics_consent,creative_role,experience_level,creative_interests,username,country,workspace_name,onboarding_completed').order('created_at', ascending: false);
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
            subtitle: Text(
              (profile['email'] ?? '').toString() +
              '\nUsername: @' + (profile['username'] ?? 'Not set').toString() +
              ' • Country: ' + (profile['country'] ?? 'Not set').toString() +
              '\nRole: ' + (profile['creative_role'] ?? 'Not provided').toString() +
              ' • ' + (profile['experience_level'] ?? 'Experience not set').toString() +
              '\nInterests: ' + ((profile['creative_interests'] as List?)?.join(', ') ?? 'Not provided') +
              '\nWorkspace: ' + (profile['workspace_name'] ?? 'Not configured').toString() +
              ' • Onboarding: ' + (profile['onboarding_completed'] == true ? 'Complete' : 'Incomplete') +
              '\nJoined: ' + (profile['created_at'] ?? '').toString(),
            ),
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
  const LuminaAccountHome({super.key, required this.child, this.returnToPrevious = false});
  final Widget child;
  final bool returnToPrevious;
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
            if (!context.mounted) return;
            if (widget.returnToPrevious) {
              Navigator.of(context).pop();
            } else {
              Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => widget.child));
            }
          }),
        ListTile(leading: const Icon(Icons.logout, color: _accent),
          title: const Text('Sign out'),
          onTap: () async {
            await Supabase.instance.client.auth.signOut();
            if (widget.returnToPrevious && context.mounted) Navigator.of(context).pop();
          }),
      ]),
    );
  }
}
).hasMatch(v.trim())
                ? 'Enter the 6-digit code' : null,
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _busy ? null : _verifySignupCode,
              style: FilledButton.styleFrom(backgroundColor: _accent, foregroundColor: Colors.white),
              child: const Text('VERIFY EMAIL'),
            ),
            TextButton(onPressed: _busy ? null : _resendVerification,
              child: const Text('Resend verification code', style: TextStyle(color: _accent))),
          ])),
      ],
      if (!_signup) Align(alignment: Alignment.centerRight,
        child: TextButton(onPressed: _busy ? null : _reset,
          child: const Text('Forgot password?', style: TextStyle(color: _accent)))),
      const SizedBox(height: 12),
      FilledButton(onPressed: _busy ? null : _submit,
        style: FilledButton.styleFrom(backgroundColor: _accent, foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16)),
        child: _busy ? const SizedBox(width: 18, height: 18,
          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          : Text(_signup ? 'CREATE ACCOUNT' : 'SIGN IN')),
      if (_googleOAuthEnabled || _appleOAuthEnabled) ...[
        const SizedBox(height: 14),
        const Row(children: [Expanded(child: Divider(color: Color(0xFF49363A))),
          Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('OR CONTINUE WITH', style: TextStyle(color: Colors.white38, fontSize: 9))),
          Expanded(child: Divider(color: Color(0xFF49363A)))]),
        const SizedBox(height: 10),
        if (_googleOAuthEnabled) OutlinedButton.icon(
          onPressed: _busy ? null : () => _oauth(OAuthProvider.google),
          icon: const Icon(Icons.g_mobiledata), label: const Text('Continue with Google')),
        if (_appleOAuthEnabled) OutlinedButton.icon(
          onPressed: _busy ? null : () => _oauth(OAuthProvider.apple),
          icon: const Icon(Icons.apple), label: const Text('Continue with Apple')),
      ],
      TextButton(onPressed: _busy ? null : () => setState(() {
        _signup = !_signup; _key.currentState?.reset(); _termsAccepted = false; _awaitingVerification = false;
      }), child: Text(_signup ? 'Already registered? Sign in' : 'New here? Create account',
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
        .select('user_id,display_name,email,created_at,analytics_consent,creative_role,experience_level,creative_interests,username,country,workspace_name,onboarding_completed').order('created_at', ascending: false);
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
            subtitle: Text(
              (profile['email'] ?? '').toString() +
              '\nUsername: @' + (profile['username'] ?? 'Not set').toString() +
              ' • Country: ' + (profile['country'] ?? 'Not set').toString() +
              '\nRole: ' + (profile['creative_role'] ?? 'Not provided').toString() +
              ' • ' + (profile['experience_level'] ?? 'Experience not set').toString() +
              '\nInterests: ' + ((profile['creative_interests'] as List?)?.join(', ') ?? 'Not provided') +
              '\nWorkspace: ' + (profile['workspace_name'] ?? 'Not configured').toString() +
              ' • Onboarding: ' + (profile['onboarding_completed'] == true ? 'Complete' : 'Incomplete') +
              '\nJoined: ' + (profile['created_at'] ?? '').toString(),
            ),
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
  const LuminaAccountHome({super.key, required this.child, this.returnToPrevious = false});
  final Widget child;
  final bool returnToPrevious;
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
            if (!context.mounted) return;
            if (widget.returnToPrevious) {
              Navigator.of(context).pop();
            } else {
              Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => widget.child));
            }
          }),
        ListTile(leading: const Icon(Icons.logout, color: _accent),
          title: const Text('Sign out'),
          onTap: () async {
            await Supabase.instance.client.auth.signOut();
            if (widget.returnToPrevious && context.mounted) Navigator.of(context).pop();
          }),
      ]),
    );
  }
}
).hasMatch(token)) {
      _message('Enter the 6-digit verification code.');
      return;
    }
    setState(() => _busy = true);
    try {
      await Supabase.instance.client.auth.verifyOTP(
        type: OtpType.signup,
        email: email,
        token: token,
      );
      if (mounted) {
        setState(() { _awaitingVerification = false; _verificationCode.clear(); });
        _message('Email verified. Your LUMINA PIXEL account is now active.');
      }
    } on AuthException catch (e) {
      if (mounted) _message(e.message);
    } catch (_) {
      if (mounted) _message('Could not verify the code. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resendVerification() async {
    final email = _email.text.trim();
    try {
      await Supabase.instance.client.auth.resend(type: OtpType.signup, email: email);
      if (mounted) _message('A new 6-digit verification code has been sent if the address is eligible.');
    } on AuthException catch (e) {
      if (mounted) _message(e.message);
    }
  }

  Future<void> _showPolicy(String title, String body) async {
    await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      backgroundColor: _panel,
      title: Text(title),
      content: SingleChildScrollView(child: Text(body, style: const TextStyle(color: Colors.white70, height: 1.5))),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close'))],
    ));
  }

  Future<void> _reset() async {
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      _message('Enter your account email first.');
      return;
    }
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(email);
      if (mounted) _message('If the account exists, a password reset email has been sent.');
    } on AuthException catch (e) {
      if (mounted) _message(e.message);
    }
  }

  Future<void> _oauth(OAuthProvider provider) async {
    setState(() => _busy = true);
    try {
      await Supabase.instance.client.auth.signInWithOAuth(
        provider,
        redirectTo: 'io.supabase.lumina-pixel://login-callback/',
      );
    } on AuthException catch (e) {
      if (mounted) _message(e.message);
    } catch (_) {
      if (mounted) _message('This sign-in provider is not available on this installation.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _dec(String label) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: Colors.white60),
    filled: true, fillColor: _bg,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFF49363A))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _accent)),
  );

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFF38272A))),
    child: Form(key: _key, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(_signup ? 'Create your account' : 'Welcome back',
        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      Text(_signup ? 'Your creative journey starts here.' : 'Sign in to continue creating.',
        style: const TextStyle(color: Colors.white54, fontSize: 12)),
      const SizedBox(height: 20),
      if (_signup) ...[
        TextFormField(controller: _name, textCapitalization: TextCapitalization.words,
          decoration: _dec('Full name'),
          validator: (v) => v == null || v.trim().length < 2 ? 'Enter your full name' : null),
        const SizedBox(height: 12),
      ],
      TextFormField(controller: _email, keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email], decoration: _dec('Email address'),
        validator: (v) => v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())
          ? 'Enter a valid email address' : null),
      const SizedBox(height: 12),
      TextFormField(controller: _password, obscureText: _obscure,
        autofillHints: [_signup ? AutofillHints.newPassword : AutofillHints.password],
        onChanged: (_) => setState(() {}),
        decoration: _dec('Password').copyWith(suffixIcon: IconButton(
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility))),
        validator: (v) => v == null || v.length < 8 ? 'Use at least 8 characters' : null),
      if (_signup) ...[
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(
            minHeight: 4, value: _passwordScore / 5,
            backgroundColor: const Color(0xFF40383A),
            valueColor: AlwaysStoppedAnimation<Color>(_passwordScore <= 1 ? Colors.redAccent :
              _passwordScore <= 3 ? Colors.orangeAccent : Colors.greenAccent)))),
          const SizedBox(width: 10),
          Text(_passwordStrength, style: const TextStyle(color: Colors.white60, fontSize: 10)),
        ]),
        const SizedBox(height: 12),
        TextFormField(controller: _confirm, obscureText: _obscureConfirm,
          decoration: _dec('Confirm password').copyWith(suffixIcon: IconButton(
            onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
            icon: Icon(_obscureConfirm ? Icons.visibility_off : Icons.visibility))),
          validator: (v) => v != _password.text ? 'Passwords do not match' : null),
        const SizedBox(height: 10),
        CheckboxListTile(
          value: _termsAccepted, onChanged: _busy ? null : (v) => setState(() => _termsAccepted = v ?? false),
          dense: true, contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading,
          activeColor: _accent,
          title: const Text('I agree to the Terms of Service and Privacy Policy.',
            style: TextStyle(color: Colors.white70, fontSize: 11)),
        ),
        Wrap(alignment: WrapAlignment.center, children: [
          TextButton(onPressed: () => _showPolicy('Terms of Service',
            'Use LUMINA PIXEL lawfully and respectfully. You are responsible for the content you create and upload. Keep your account credentials private. We may suspend access for abuse, unlawful activity or security risks. Your designs remain yours.'),
            child: const Text('Read Terms of Service', style: TextStyle(color: _accent, fontSize: 10))),
          TextButton(onPressed: () => _showPolicy('Privacy Policy',
            'LUMINA PIXEL uses your account details and onboarding choices to provide your creative workspace. Profile data is stored securely in your account. Profile images are kept in private storage. Usage analytics are optional and controlled separately in account settings. We do not collect the content of your designs for usage analytics.'),
            child: const Text('Read Privacy Policy', style: TextStyle(color: _accent, fontSize: 10))),
        ]),
      ],
      if (_awaitingVerification && _signup) ...[
        const SizedBox(height: 10),
        Container(padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: _bg, borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF49363A))),
          child: Column(children: [
            const Text('Verify your email address to activate your account.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 11)),
            TextButton(onPressed: _busy ? null : _resendVerification,
              child: const Text('Resend verification email', style: TextStyle(color: _accent))),
          ])),
      ],
      if (!_signup) Align(alignment: Alignment.centerRight,
        child: TextButton(onPressed: _busy ? null : _reset,
          child: const Text('Forgot password?', style: TextStyle(color: _accent)))),
      const SizedBox(height: 12),
      FilledButton(onPressed: _busy ? null : _submit,
        style: FilledButton.styleFrom(backgroundColor: _accent, foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16)),
        child: _busy ? const SizedBox(width: 18, height: 18,
          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          : Text(_signup ? 'CREATE ACCOUNT' : 'SIGN IN')),
      if (_googleOAuthEnabled || _appleOAuthEnabled) ...[
        const SizedBox(height: 14),
        const Row(children: [Expanded(child: Divider(color: Color(0xFF49363A))),
          Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('OR CONTINUE WITH', style: TextStyle(color: Colors.white38, fontSize: 9))),
          Expanded(child: Divider(color: Color(0xFF49363A)))]),
        const SizedBox(height: 10),
        if (_googleOAuthEnabled) OutlinedButton.icon(
          onPressed: _busy ? null : () => _oauth(OAuthProvider.google),
          icon: const Icon(Icons.g_mobiledata), label: const Text('Continue with Google')),
        if (_appleOAuthEnabled) OutlinedButton.icon(
          onPressed: _busy ? null : () => _oauth(OAuthProvider.apple),
          icon: const Icon(Icons.apple), label: const Text('Continue with Apple')),
      ],
      TextButton(onPressed: _busy ? null : () => setState(() {
        _signup = !_signup; _key.currentState?.reset(); _termsAccepted = false; _awaitingVerification = false;
      }), child: Text(_signup ? 'Already registered? Sign in' : 'New here? Create account',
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
        .select('user_id,display_name,email,created_at,analytics_consent,creative_role,experience_level,creative_interests,username,country,workspace_name,onboarding_completed').order('created_at', ascending: false);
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
            subtitle: Text(
              (profile['email'] ?? '').toString() +
              '\nUsername: @' + (profile['username'] ?? 'Not set').toString() +
              ' • Country: ' + (profile['country'] ?? 'Not set').toString() +
              '\nRole: ' + (profile['creative_role'] ?? 'Not provided').toString() +
              ' • ' + (profile['experience_level'] ?? 'Experience not set').toString() +
              '\nInterests: ' + ((profile['creative_interests'] as List?)?.join(', ') ?? 'Not provided') +
              '\nWorkspace: ' + (profile['workspace_name'] ?? 'Not configured').toString() +
              ' • Onboarding: ' + (profile['onboarding_completed'] == true ? 'Complete' : 'Incomplete') +
              '\nJoined: ' + (profile['created_at'] ?? '').toString(),
            ),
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
  const LuminaAccountHome({super.key, required this.child, this.returnToPrevious = false});
  final Widget child;
  final bool returnToPrevious;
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
            if (!context.mounted) return;
            if (widget.returnToPrevious) {
              Navigator.of(context).pop();
            } else {
              Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => widget.child));
            }
          }),
        ListTile(leading: const Icon(Icons.logout, color: _accent),
          title: const Text('Sign out'),
          onTap: () async {
            await Supabase.instance.client.auth.signOut();
            if (widget.returnToPrevious && context.mounted) Navigator.of(context).pop();
          }),
      ]),
    );
  }
}
