import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:supabase_flutter/supabase_flutter.dart';

const _onAccent = Color(0xFFE34B55);
const _onBg = Color(0xFF101012);
const _onPanel = Color(0xFF191719);
const _onBorder = Color(0xFF38272A);
final ValueNotifier<ThemeMode> luminaThemeMode = ValueNotifier<ThemeMode>(ThemeMode.dark);

class LuminaOnboardingFlow extends StatefulWidget {
  const LuminaOnboardingFlow({super.key, required this.child});
  final Widget child;
  @override
  State<LuminaOnboardingFlow> createState() => _LuminaOnboardingFlowState();
}

class _LuminaOnboardingFlowState extends State<LuminaOnboardingFlow> {
  final _db = Supabase.instance.client;
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _bio = TextEditingController();
  final _workspace = TextEditingController();
  final _width = TextEditingController(text: '1080');
  final _height = TextEditingController(text: '1080');
  Timer? _autosave;
  bool _loading = true, _saving = false, _usernameChecking = false;
  bool _usernameAvailable = false;
  String? _error, _avatarPath, _avatarUrl;
  int _step = 1;
  String? _country;
  String _language = 'English';
  String _role = 'Graphic designer';
  String _experience = 'Beginner';
  String _theme = 'system';
  String _workspaceLevel = 'Beginner';
  String _unit = 'px';
  String _layout = 'standard';
  final Set<String> _interests = {};
  static const _interestList = <String>[
    'Logo Design', 'Brand Identity', 'Poster Design', 'Flyer Design',
    'Social Media Design', 'Typography', 'Vector Illustration',
    'Digital Illustration', 'Marketing Graphics', 'Presentation Design',
    'UI Design', 'Creative Artwork',
  ];
  static const _countries = <String>[
    'Nigeria','Ghana','Kenya','South Africa','Uganda','Tanzania','Rwanda',
    'United States','Canada','United Kingdom','Ireland','India','Pakistan',
    'Australia','New Zealand','Germany','France','Italy','Spain','Netherlands',
    'Brazil','Japan','South Korea','United Arab Emirates','Saudi Arabia','Other',
  ];
  static const _languages = <String>['English','French','Spanish','Portuguese','Arabic','Hindi','Swahili'];
  static const _roles = <String>[
    'Graphic designer','Brand / logo designer','Photographer','Illustrator',
    'Content creator','UI / UX designer','Digital artist','Student','Other / hobbyist',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _name.addListener(_scheduleAutosave);
    _username.addListener(_scheduleAutosave);
    _bio.addListener(_scheduleAutosave);
    _workspace.addListener(_scheduleAutosave);
    _width.addListener(_scheduleAutosave);
    _height.addListener(_scheduleAutosave);
  }

  @override
  void dispose() {
    _autosave?.cancel();
    _name.dispose(); _username.dispose(); _bio.dispose(); _workspace.dispose();
    _width.dispose(); _height.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final user = _db.auth.currentUser;
      if (user == null) throw StateError('Your session has expired. Please sign in again.');
      final row = await _db.from('lumina_profiles').select().eq('user_id', user.id).maybeSingle();
      if (row == null) throw StateError('Your account profile could not be found. Please sign out and sign in again.');
      if (row['onboarding_completed'] == true) {
        if (mounted) {
          setState(() => _loading = false);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => widget.child));
          });
        }
        return;
      }
      _name.text = (row['display_name'] ?? user.userMetadata?['display_name'] ?? '').toString();
      _username.text = (row['username'] ?? '').toString();
      _bio.text = (row['bio'] ?? '').toString();
      _country = _countries.contains(row['country']?.toString()) ? row['country']?.toString() : null;
      _language = (row['preferred_language'] ?? 'English').toString();
      _avatarPath = row['avatar_path']?.toString();
      _role = (row['creative_role'] ?? _roles.first).toString();
      if (!_roles.contains(_role)) _role = _roles.first;
      _experience = (row['experience_level'] ?? 'Beginner').toString();
      if (!['Beginner','Intermediate','Advanced','Professional'].contains(_experience)) _experience = 'Beginner';
      final savedInterests = row['creative_interests'];
      if (savedInterests is List) _interests.addAll(savedInterests.map((e) => e.toString()));
      _workspace.text = (row['workspace_name'] ?? '').toString();
      if (_workspace.text.trim().isEmpty) {
        _workspace.text = '${_name.text.trim().isEmpty ? 'My' : _name.text.trim()} Studio';
      }
      _theme = (row['theme_preference'] ?? 'system').toString();
      luminaThemeMode.value = _theme == 'light' ? ThemeMode.light : _theme == 'dark' ? ThemeMode.dark : ThemeMode.system;
      _workspaceLevel = (row['workspace_experience'] ?? 'Beginner').toString();
      _unit = (row['measurement_unit'] ?? 'px').toString();
      _layout = (row['workspace_layout'] ?? 'standard').toString();
      _width.text = (row['default_canvas_width'] ?? 1080).toString();
      _height.text = (row['default_canvas_height'] ?? 1080).toString();
      _step = ((row['onboarding_step'] as num?)?.toInt() ?? 1).clamp(1, 4).toInt();
      if (_avatarPath != null && _avatarPath!.isNotEmpty) {
        _avatarUrl = await _db.storage.from('lumina-avatars').createSignedUrl(_avatarPath!, 3600);
      }
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      if (mounted) setState(() { _error = e.toString().replaceFirst('Bad state: ', ''); _loading = false; });
    }
  }

  void _scheduleAutosave() {
    _autosave?.cancel();
    _autosave = Timer(const Duration(milliseconds: 850), () {
      if (!mounted || _loading) return;
      unawaited(_saveDraft());
    });
  }

  Future<void> _saveDraft() async {
    final user = _db.auth.currentUser;
    if (user == null) return;
    try {
      final draft = <String, dynamic>{
        'display_name': _name.text.trim(),
        'bio': _bio.text.trim().isEmpty ? null : _bio.text.trim(),
        'country': _country,
        'preferred_language': _language,
        'creative_role': _role,
        'experience_level': _experience,
        'creative_interests': _interests.toList(),
        'workspace_name': _workspace.text.trim().isEmpty ? null : _workspace.text.trim(),
        'theme_preference': _theme,
        'workspace_experience': _workspaceLevel,
        'measurement_unit': _unit,
        'default_canvas_width': _safeDimension(_width.text, 1080),
        'default_canvas_height': _safeDimension(_height.text, 1080),
        'workspace_layout': _layout,
        'onboarding_step': _step,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
      final candidate = _username.text.trim();
      if (RegExp(r'^[a-zA-Z0-9_]{3,24}$').hasMatch(candidate)) {
        try {
          final available = await _db.rpc(
            'lumina_username_available',
            params: {'candidate': candidate},
          );
          if (available == true) draft['username'] = candidate.toLowerCase();
        } catch (_) {
          // Username is checked again before the profile stage can be completed.
        }
      }
      await _db.from('lumina_profiles').update(draft).eq('user_id', user.id);
    } catch (_) {
      // Draft autosave is best-effort; Continue always performs a confirmed save.
    }
  }

  int _safeDimension(String value, int fallback) {
    final parsed = int.tryParse(value);
    return parsed != null && parsed >= 16 && parsed <= 12000 ? parsed : fallback;
  }

  Future<bool> _checkUsername() async {
    final value = _username.text.trim();
    if (!RegExp(r'^[a-zA-Z0-9_]{3,24}$').hasMatch(value)) {
      _toast('Username must be 3–24 characters using letters, numbers or underscores.');
      return false;
    }
    setState(() { _usernameChecking = true; _usernameAvailable = false; });
    try {
      final available = await _db.rpc('lumina_username_available', params: {'candidate': value});
      _usernameAvailable = available == true;
      if (!_usernameAvailable) _toast('That username is already taken. Try another one.');
      return _usernameAvailable;
    } catch (_) {
      _toast('Could not check username availability. Check your connection and try again.');
      return false;
    } finally {
      if (mounted) setState(() => _usernameChecking = false);
    }
  }

  Future<void> _pickAvatar() async {
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
      if (result == null || result.files.single.bytes == null) return;
      final raw = result.files.single.bytes!;
      final decoded = img.decodeImage(raw);
      if (decoded == null) throw const FormatException('This image could not be opened.');
      final shortest = decoded.width < decoded.height ? decoded.width : decoded.height;
      final left = (decoded.width - shortest) ~/ 2;
      final top = (decoded.height - shortest) ~/ 2;
      final square = img.copyCrop(decoded, x: left, y: top, width: shortest, height: shortest);
      final optimized = Uint8List.fromList(img.encodeJpg(img.copyResize(square, width: 512, height: 512), quality: 86));
      final user = _db.auth.currentUser!;
      final path = '${user.id}/avatar.jpg';
      await _db.storage.from('lumina-avatars').uploadBinary(path, optimized,
        fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true));
      final signed = await _db.storage.from('lumina-avatars').createSignedUrl(path, 3600);
      if (!mounted) return;
      setState(() { _avatarPath = path; _avatarUrl = signed; });
      _scheduleAutosave();
    } catch (e) {
      _toast('Profile picture upload failed: ${e.toString()}');
    }
  }

  Future<void> _continue() async {
    if (_saving) return;
    if (_step == 1) {
      if (_name.text.trim().length < 2) { _toast('Enter your full name.'); return; }
      if (_country == null) { _toast('Select your country.'); return; }
      if (!await _checkUsername()) return;
    } else if (_step == 2) {
      if (_interests.isEmpty) { _toast('Select at least one creative interest.'); return; }
    } else if (_step == 3) {
      if (_workspace.text.trim().isEmpty) { _toast('Enter a workspace name.'); return; }
      final w = int.tryParse(_width.text), h = int.tryParse(_height.text);
      if (w == null || h == null || w < 16 || h < 16 || w > 12000 || h > 12000) {
        _toast('Canvas dimensions must be between 16 and 12,000.'); return;
      }
    }
    setState(() => _saving = true);
    try {
      final user = _db.auth.currentUser!;
      if (_step == 1) {
        await _db.from('lumina_profiles').update({
          'display_name': _name.text.trim(),
          'username': _username.text.trim().toLowerCase(),
          'country': _country,
          'preferred_language': _language,
          'bio': _bio.text.trim().isEmpty ? null : _bio.text.trim(),
          'avatar_path': _avatarPath,
          'onboarding_step': 2,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('user_id', user.id);
      } else if (_step == 2) {
        await _db.from('lumina_profiles').update({
          'creative_role': _role, 'experience_level': _experience,
          'creative_interests': _interests.toList(),
          'onboarding_step': 3, 'updated_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('user_id', user.id);
      } else if (_step == 3) {
        await _db.from('lumina_profiles').update({
          'workspace_name': _workspace.text.trim(),
          'theme_preference': _theme,
          'workspace_experience': _workspaceLevel,
          'measurement_unit': _unit,
          'default_canvas_width': int.parse(_width.text),
          'default_canvas_height': int.parse(_height.text),
          'workspace_layout': _layout,
          'onboarding_step': 4,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('user_id', user.id);
      }
      _autosave?.cancel();
      if (mounted) setState(() { _step++; _saving = false; });
    } on PostgrestException catch (e) {
      if (mounted) setState(() => _saving = false);
      _toast(e.message);
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      _toast('Could not save your progress. Check your connection and try again.');
    }
  }

  Future<void> _back() async {
    if (_step <= 1 || _saving) return;
    await _saveDraft();
    if (mounted) setState(() => _step--);
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final user = _db.auth.currentUser!;
      await _db.from('lumina_profiles').update({
        'onboarding_completed': true, 'onboarding_step': 5,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('user_id', user.id);
      luminaThemeMode.value = _theme == 'light' ? ThemeMode.light : _theme == 'dark' ? ThemeMode.dark : ThemeMode.system;
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => widget.child));
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        _toast('We could not finish setting up your workspace. Please try again.');
      }
    }
  }

  void _toast(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  InputDecoration _dec(String label, {String? hint}) => InputDecoration(
    labelText: label, hintText: hint, filled: true, fillColor: _onBg,
    labelStyle: const TextStyle(color: Colors.white60),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _onBorder)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _onAccent)),
  );

  Widget _field(String label, TextEditingController controller, {String? hint, TextInputType? type}) =>
    TextField(controller: controller, keyboardType: type, decoration: _dec(label, hint: hint));

  Widget _progress() {
    const labels = ['Account','Profile','Preferences','Workspace','Complete'];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Text('LUMINA PIXEL', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.6)),
        const Spacer(),
        Text('STEP ${_step + 1} OF 5', style: const TextStyle(color: _onAccent, fontSize: 10, fontWeight: FontWeight.w800)),
      ]),
      const SizedBox(height: 18),
      Row(children: List.generate(5, (i) => Expanded(child: Container(
        height: 3, margin: EdgeInsets.only(right: i == 4 ? 0 : 6),
        decoration: BoxDecoration(color: i <= _step ? _onAccent : const Color(0xFF40383A),
          borderRadius: BorderRadius.circular(4)),
      )))),
      const SizedBox(height: 9),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: List.generate(5, (i) =>
        Text(labels[i], style: TextStyle(fontSize: 9, color: i <= _step ? Colors.white : Colors.white38,
          fontWeight: i == _step ? FontWeight.w800 : FontWeight.w500)))),
    ]);
  }

  Widget _profileStep() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Let’s make this yours.', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
    const SizedBox(height: 7),
    const Text('Set up your creative identity. You can update these details later.',
      style: TextStyle(color: Colors.white60, height: 1.5)),
    const SizedBox(height: 22),
    Center(child: GestureDetector(onTap: _pickAvatar, child: Stack(children: [
      CircleAvatar(radius: 43, backgroundColor: const Color(0xFF332326),
        backgroundImage: _avatarUrl == null ? null : NetworkImage(_avatarUrl!),
        child: _avatarUrl == null ? const Icon(Icons.person_outline, size: 38, color: Colors.white70) : null),
      Positioned(right: 0, bottom: 0, child: Container(padding: const EdgeInsets.all(7),
        decoration: const BoxDecoration(color: _onAccent, shape: BoxShape.circle),
        child: const Icon(Icons.camera_alt_outlined, size: 15, color: Colors.white))),
    ]))),
    const SizedBox(height: 8),
    const Center(child: Text('ADD PROFILE PICTURE  •  OPTIONAL', style: TextStyle(fontSize: 9, color: Colors.white54, letterSpacing: .8))),
    const SizedBox(height: 20),
    _field('Full name', _name),
    const SizedBox(height: 13),
    TextField(controller: _username, onChanged: (_) => setState(() => _usernameAvailable = false),
      decoration: _dec('Username', hint: 'yourname').copyWith(
        prefixText: '@', suffixIcon: _usernameChecking
          ? const Padding(padding: EdgeInsets.all(13), child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)))
          : _usernameAvailable ? const Icon(Icons.check_circle, color: Colors.greenAccent) : null)),
    const SizedBox(height: 13),
    DropdownButtonFormField<String>(value: _country, dropdownColor: _onPanel, decoration: _dec('Country'),
      items: _countries.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
      onChanged: (v) { setState(() => _country = v); _scheduleAutosave(); }),
    const SizedBox(height: 13),
    DropdownButtonFormField<String>(value: _language, dropdownColor: _onPanel, decoration: _dec('Preferred language'),
      items: _languages.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
      onChanged: (v) { if (v != null) { setState(() => _language = v); _scheduleAutosave(); } }),
    const SizedBox(height: 13),
    _field('Short bio (optional)', _bio, hint: 'A little about your creative work'),
  ]);

  Widget _preferencesStep() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('What inspires your work?', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
    const SizedBox(height: 7),
    const Text('Choose the creative areas you enjoy. We’ll use these to shape recommendations.',
      style: TextStyle(color: Colors.white60, height: 1.5)),
    const SizedBox(height: 20),
    const Text('YOUR CREATIVE ROLE', style: TextStyle(color: _onAccent, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
    const SizedBox(height: 8),
    DropdownButtonFormField<String>(value: _role, dropdownColor: _onPanel, decoration: _dec('I am a…'),
      items: _roles.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
      onChanged: (v) { if (v != null) { setState(() => _role = v); _scheduleAutosave(); } }),
    const SizedBox(height: 14),
    const Text('EXPERIENCE LEVEL', style: TextStyle(color: _onAccent, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
    const SizedBox(height: 8),
    Wrap(spacing: 8, children: ['Beginner','Intermediate','Advanced','Professional'].map((v) =>
      ChoiceChip(label: Text(v), selected: _experience == v,
        selectedColor: _onAccent.withValues(alpha: .22),
        side: BorderSide(color: _experience == v ? _onAccent : _onBorder),
        onSelected: (_) { setState(() => _experience = v); _scheduleAutosave(); })).toList()),
    const SizedBox(height: 18),
    const Text('SELECT YOUR INTERESTS', style: TextStyle(color: _onAccent, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
    const SizedBox(height: 9),
    LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth > 650 ? 3 : 2;
      return GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: columns, childAspectRatio: 2.8, crossAxisSpacing: 9, mainAxisSpacing: 9,
        children: _interestList.map((item) {
          final selected = _interests.contains(item);
          return InkWell(onTap: () => setState(() {
            if (selected) { _interests.remove(item); } else { _interests.add(item); }
            _scheduleAutosave();
          }), borderRadius: BorderRadius.circular(12), child: AnimatedContainer(duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: selected ? _onAccent.withValues(alpha: .15) : _onBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: selected ? _onAccent : _onBorder)),
            child: Row(children: [
              Icon(selected ? Icons.check_circle : Icons.circle_outlined, size: 16, color: selected ? _onAccent : Colors.white38),
              const SizedBox(width: 7), Expanded(child: Text(item, style: const TextStyle(fontSize: 11), maxLines: 2)),
            ])));
        }).toList());
    }),
    const SizedBox(height: 10),
    Text('${_interests.length} selected', style: const TextStyle(color: Colors.white54, fontSize: 11)),
  ]);

  Widget _workspaceStep() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Your studio, your way.', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
    const SizedBox(height: 7),
    const Text('Choose a comfortable workspace setup. You can refine it anytime.',
      style: TextStyle(color: Colors.white60, height: 1.5)),
    const SizedBox(height: 20),
    _field('Workspace name', _workspace),
    const SizedBox(height: 18),
    const Text('APPEARANCE', style: TextStyle(color: _onAccent, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
    const SizedBox(height: 8),
    Wrap(spacing: 8, children: [
      _choice('Dark','dark',_theme, (v){setState(()=>_theme=v);_scheduleAutosave();}, Icons.dark_mode_outlined),
      _choice('Light','light',_theme, (v){setState(()=>_theme=v);_scheduleAutosave();}, Icons.light_mode_outlined),
      _choice('System','system',_theme, (v){setState(()=>_theme=v);_scheduleAutosave();}, Icons.settings_suggest_outlined),
    ]),
    const SizedBox(height: 18),
    const Text('WORKSPACE EXPERIENCE', style: TextStyle(color: _onAccent, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
    const SizedBox(height: 8),
    Wrap(spacing: 8, children: ['Beginner','Intermediate','Professional'].map((v) =>
      ChoiceChip(label: Text(v), selected: _workspaceLevel == v,
        selectedColor: _onAccent.withValues(alpha: .22),
        onSelected: (_) { setState(()=>_workspaceLevel=v); _scheduleAutosave(); })).toList()),
    const SizedBox(height: 18),
    const Text('CANVAS DEFAULTS', style: TextStyle(color: _onAccent, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
    const SizedBox(height: 8),
    Row(children: [
      Expanded(child: _field('Width',_width,type:TextInputType.number)),
      const SizedBox(width: 10),
      Expanded(child: _field('Height',_height,type:TextInputType.number)),
      const SizedBox(width: 10),
      SizedBox(width: 92, child: DropdownButtonFormField<String>(value:_unit,dropdownColor:_onPanel,
        decoration:_dec('Unit'),items:['px','in','cm','mm'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),
        onChanged:(v){if(v!=null){setState(()=>_unit=v);_scheduleAutosave();}})),
    ]),
    const SizedBox(height: 18),
    const Text('WORKSPACE ARRANGEMENT', style: TextStyle(color: _onAccent, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
    const SizedBox(height: 8),
    Wrap(spacing: 8, children: [
      _choice('Standard','standard',_layout,(v){setState(()=>_layout=v);_scheduleAutosave();},Icons.dashboard_outlined),
      _choice('Focused','focused',_layout,(v){setState(()=>_layout=v);_scheduleAutosave();},Icons.center_focus_strong),
      _choice('Compact','compact',_layout,(v){setState(()=>_layout=v);_scheduleAutosave();},Icons.view_compact_outlined),
    ]),
  ]);

  Widget _choice(String label,String value,String selected,ValueChanged<String> onTap,IconData icon) =>
    ChoiceChip(avatar: Icon(icon,size:15,color:selected==value?_onAccent:Colors.white60),
      label:Text(label),selected:selected==value,selectedColor:_onAccent.withValues(alpha:.2),
      side:BorderSide(color:selected==value?_onAccent:_onBorder),onSelected:(_)=>onTap(value));

  Widget _welcomeStep() => Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
    const SizedBox(height: 12),
    CircleAvatar(radius: 43, backgroundColor: const Color(0xFF332326),
      backgroundImage: _avatarUrl == null ? null : NetworkImage(_avatarUrl!),
      child: _avatarUrl == null ? const Icon(Icons.person_outline,size:38,color:Colors.white70) : null),
    const SizedBox(height: 20),
    const Text('WELCOME TO LUMINA PIXEL', textAlign: TextAlign.center,
      style: TextStyle(color:_onAccent,fontSize:11,fontWeight:FontWeight.w900,letterSpacing:1.6)),
    const SizedBox(height: 10),
    const Text('Your creative workspace is ready.',textAlign:TextAlign.center,
      style:TextStyle(fontSize:26,fontWeight:FontWeight.w800)),
    const SizedBox(height: 8),
    const Text('Let’s bring your ideas to life.',textAlign:TextAlign.center,
      style:TextStyle(color:Colors.white60,height:1.5)),
    const SizedBox(height: 24),
    Container(width:double.infinity,padding:const EdgeInsets.all(18),
      decoration:BoxDecoration(color:_onBg,borderRadius:BorderRadius.circular(14),border:Border.all(color:_onBorder)),
      child:Column(children:[
        Text('@${_username.text.trim()}',style:const TextStyle(fontSize:17,fontWeight:FontWeight.w800)),
        const SizedBox(height:5),
        Text(_workspace.text.trim(),style:const TextStyle(color:Colors.white60)),
        const SizedBox(height:10),
        Text('${_country ?? ''}  •  ${_experience}',style:const TextStyle(color:Colors.white38,fontSize:11)),
      ])),
    const SizedBox(height:20),
    const Text('Your profile, creative preferences and workspace settings are saved securely to your account.',
      textAlign:TextAlign.center,style:TextStyle(color:Colors.white54,fontSize:12,height:1.5)),
  ]);

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(backgroundColor:_onBg,body:Center(child:CircularProgressIndicator(color:_onAccent)));
    if (_error != null) return Scaffold(backgroundColor:_onBg,body:Center(child:Padding(padding:const EdgeInsets.all(28),
      child:Column(mainAxisSize:MainAxisSize.min,children:[
        const Icon(Icons.cloud_off_outlined,color:_onAccent,size:38),const SizedBox(height:14),
        Text(_error!,textAlign:TextAlign.center,style:const TextStyle(color:Colors.white70)),
        const SizedBox(height:18),FilledButton(onPressed:()=>setState(()=>_loadProfile()),child:const Text('Retry')),
        TextButton(onPressed:()=>_db.auth.signOut(),child:const Text('Sign out')),
      ]))));
    final titles = ['Profile completion','Creative preferences','Workspace configuration','All set'];
    final content = [_profileStep(),_preferencesStep(),_workspaceStep(),_welcomeStep()];
    return Scaffold(backgroundColor:_onBg,body:SafeArea(child:Center(child:ConstrainedBox(
      constraints:const BoxConstraints(maxWidth:760),child:Padding(padding:const EdgeInsets.symmetric(horizontal:22,vertical:18),
      child:Column(children:[
        _progress(),const SizedBox(height:25),
        Expanded(child:Container(width:double.infinity,padding:const EdgeInsets.all(22),
          decoration:BoxDecoration(color:_onPanel,borderRadius:BorderRadius.circular(20),border:Border.all(color:_onBorder)),
          child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            if (_step < 4) Text(titles[_step-1],style:const TextStyle(color:_onAccent,fontSize:10,fontWeight:FontWeight.w800,letterSpacing:1)),
            const SizedBox(height:8),
            Expanded(child:SingleChildScrollView(child:content[(_step-1).clamp(0,3)])),
          ]))),
        const SizedBox(height:16),
        Row(children:[
          if(_step>1) OutlinedButton(onPressed:_saving?null:_back,child:const Text('Back')),
          const Spacer(),
          SizedBox(height:50,child:FilledButton(
            onPressed:_saving?null:(_step==4?_finish:_continue),
            style:FilledButton.styleFrom(backgroundColor:_onAccent,foregroundColor:Colors.white,
              padding:const EdgeInsets.symmetric(horizontal:24)),
            child:_saving?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white))
              :Text(_step==4?'ENTER LUMINA PIXEL':'Continue'),
          )),
        ]),
      ]))))));
  }
}
).hasMatch(candidate)) {
        try {
          if (await _db.rpc('lumina_username_available', params: {'candidate': candidate}) == true) {
            draft['username'] = candidate.toLowerCase();
          }
        } catch (_) {}
      }
      await _db.from('lumina_profiles').update(draft).eq('user_id', user.id);
    } catch (_) {
      // Draft autosave is best-effort; Continue always performs a confirmed save.
    }
  }

  int _safeDimension(String value, int fallback) {
    final parsed = int.tryParse(value);
    return parsed != null && parsed >= 16 && parsed <= 12000 ? parsed : fallback;
  }

  Future<bool> _checkUsername() async {
    final value = _username.text.trim();
    if (!RegExp(r'^[a-zA-Z0-9_]{3,24}$').hasMatch(value)) {
      _toast('Username must be 3–24 characters using letters, numbers or underscores.');
      return false;
    }
    setState(() { _usernameChecking = true; _usernameAvailable = false; });
    try {
      final available = await _db.rpc('lumina_username_available', params: {'candidate': value});
      _usernameAvailable = available == true;
      if (!_usernameAvailable) _toast('That username is already taken. Try another one.');
      return _usernameAvailable;
    } catch (_) {
      _toast('Could not check username availability. Check your connection and try again.');
      return false;
    } finally {
      if (mounted) setState(() => _usernameChecking = false);
    }
  }

  Future<void> _pickAvatar() async {
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
      if (result == null || result.files.single.bytes == null) return;
      final raw = result.files.single.bytes!;
      final decoded = img.decodeImage(raw);
      if (decoded == null) throw const FormatException('This image could not be opened.');
      final shortest = decoded.width < decoded.height ? decoded.width : decoded.height;
      final left = (decoded.width - shortest) ~/ 2;
      final top = (decoded.height - shortest) ~/ 2;
      final square = img.copyCrop(decoded, x: left, y: top, width: shortest, height: shortest);
      final optimized = Uint8List.fromList(img.encodeJpg(img.copyResize(square, width: 512, height: 512), quality: 86));
      final user = _db.auth.currentUser!;
      final path = '${user.id}/avatar.jpg';
      await _db.storage.from('lumina-avatars').uploadBinary(path, optimized,
        fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true));
      final signed = await _db.storage.from('lumina-avatars').createSignedUrl(path, 3600);
      if (!mounted) return;
      setState(() { _avatarPath = path; _avatarUrl = signed; });
      _scheduleAutosave();
    } catch (e) {
      _toast('Profile picture upload failed: ${e.toString()}');
    }
  }

  Future<void> _continue() async {
    if (_saving) return;
    if (_step == 1) {
      if (_name.text.trim().length < 2) { _toast('Enter your full name.'); return; }
      if (_country == null) { _toast('Select your country.'); return; }
      if (!await _checkUsername()) return;
    } else if (_step == 2) {
      if (_interests.isEmpty) { _toast('Select at least one creative interest.'); return; }
    } else if (_step == 3) {
      if (_workspace.text.trim().isEmpty) { _toast('Enter a workspace name.'); return; }
      final w = int.tryParse(_width.text), h = int.tryParse(_height.text);
      if (w == null || h == null || w < 16 || h < 16 || w > 12000 || h > 12000) {
        _toast('Canvas dimensions must be between 16 and 12,000.'); return;
      }
    }
    setState(() => _saving = true);
    try {
      final user = _db.auth.currentUser!;
      if (_step == 1) {
        await _db.from('lumina_profiles').update({
          'display_name': _name.text.trim(),
          'username': _username.text.trim().toLowerCase(),
          'country': _country,
          'preferred_language': _language,
          'bio': _bio.text.trim().isEmpty ? null : _bio.text.trim(),
          'avatar_path': _avatarPath,
          'onboarding_step': 2,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('user_id', user.id);
      } else if (_step == 2) {
        await _db.from('lumina_profiles').update({
          'creative_role': _role, 'experience_level': _experience,
          'creative_interests': _interests.toList(),
          'onboarding_step': 3, 'updated_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('user_id', user.id);
      } else if (_step == 3) {
        await _db.from('lumina_profiles').update({
          'workspace_name': _workspace.text.trim(),
          'theme_preference': _theme,
          'workspace_experience': _workspaceLevel,
          'measurement_unit': _unit,
          'default_canvas_width': int.parse(_width.text),
          'default_canvas_height': int.parse(_height.text),
          'workspace_layout': _layout,
          'onboarding_step': 4,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('user_id', user.id);
      }
      _autosave?.cancel();
      if (mounted) setState(() { _step++; _saving = false; });
    } on PostgrestException catch (e) {
      if (mounted) setState(() => _saving = false);
      _toast(e.message);
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      _toast('Could not save your progress. Check your connection and try again.');
    }
  }

  Future<void> _back() async {
    if (_step <= 1 || _saving) return;
    await _saveDraft();
    if (mounted) setState(() => _step--);
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final user = _db.auth.currentUser!;
      await _db.from('lumina_profiles').update({
        'onboarding_completed': true, 'onboarding_step': 5,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('user_id', user.id);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => widget.child));
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        _toast('We could not finish setting up your workspace. Please try again.');
      }
    }
  }

  void _toast(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  InputDecoration _dec(String label, {String? hint}) => InputDecoration(
    labelText: label, hintText: hint, filled: true, fillColor: _onBg,
    labelStyle: const TextStyle(color: Colors.white60),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _onBorder)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _onAccent)),
  );

  Widget _field(String label, TextEditingController controller, {String? hint, TextInputType? type}) =>
    TextField(controller: controller, keyboardType: type, decoration: _dec(label, hint: hint));

  Widget _progress() {
    const labels = ['Account','Profile','Preferences','Workspace','Complete'];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Text('LUMINA PIXEL', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.6)),
        const Spacer(),
        Text('STEP ${_step + 1} OF 5', style: const TextStyle(color: _onAccent, fontSize: 10, fontWeight: FontWeight.w800)),
      ]),
      const SizedBox(height: 18),
      Row(children: List.generate(5, (i) => Expanded(child: Container(
        height: 3, margin: EdgeInsets.only(right: i == 4 ? 0 : 6),
        decoration: BoxDecoration(color: i <= _step ? _onAccent : const Color(0xFF40383A),
          borderRadius: BorderRadius.circular(4)),
      )))),
      const SizedBox(height: 9),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: List.generate(5, (i) =>
        Text(labels[i], style: TextStyle(fontSize: 9, color: i <= _step ? Colors.white : Colors.white38,
          fontWeight: i == _step ? FontWeight.w800 : FontWeight.w500)))),
    ]);
  }

  Widget _profileStep() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Let’s make this yours.', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
    const SizedBox(height: 7),
    const Text('Set up your creative identity. You can update these details later.',
      style: TextStyle(color: Colors.white60, height: 1.5)),
    const SizedBox(height: 22),
    Center(child: GestureDetector(onTap: _pickAvatar, child: Stack(children: [
      CircleAvatar(radius: 43, backgroundColor: const Color(0xFF332326),
        backgroundImage: _avatarUrl == null ? null : NetworkImage(_avatarUrl!),
        child: _avatarUrl == null ? const Icon(Icons.person_outline, size: 38, color: Colors.white70) : null),
      Positioned(right: 0, bottom: 0, child: Container(padding: const EdgeInsets.all(7),
        decoration: const BoxDecoration(color: _onAccent, shape: BoxShape.circle),
        child: const Icon(Icons.camera_alt_outlined, size: 15, color: Colors.white))),
    ]))),
    const SizedBox(height: 8),
    const Center(child: Text('ADD PROFILE PICTURE  •  OPTIONAL', style: TextStyle(fontSize: 9, color: Colors.white54, letterSpacing: .8))),
    const SizedBox(height: 20),
    _field('Full name', _name),
    const SizedBox(height: 13),
    TextField(controller: _username, onChanged: (_) => setState(() => _usernameAvailable = false),
      decoration: _dec('Username', hint: 'yourname').copyWith(
        prefixText: '@', suffixIcon: _usernameChecking
          ? const Padding(padding: EdgeInsets.all(13), child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)))
          : _usernameAvailable ? const Icon(Icons.check_circle, color: Colors.greenAccent) : null)),
    const SizedBox(height: 13),
    DropdownButtonFormField<String>(value: _country, dropdownColor: _onPanel, decoration: _dec('Country'),
      items: _countries.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
      onChanged: (v) { setState(() => _country = v); _scheduleAutosave(); }),
    const SizedBox(height: 13),
    DropdownButtonFormField<String>(value: _language, dropdownColor: _onPanel, decoration: _dec('Preferred language'),
      items: _languages.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
      onChanged: (v) { if (v != null) { setState(() => _language = v); _scheduleAutosave(); } }),
    const SizedBox(height: 13),
    _field('Short bio (optional)', _bio, hint: 'A little about your creative work'),
  ]);

  Widget _preferencesStep() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('What inspires your work?', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
    const SizedBox(height: 7),
    const Text('Choose the creative areas you enjoy. We’ll use these to shape recommendations.',
      style: TextStyle(color: Colors.white60, height: 1.5)),
    const SizedBox(height: 20),
    const Text('YOUR CREATIVE ROLE', style: TextStyle(color: _onAccent, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
    const SizedBox(height: 8),
    DropdownButtonFormField<String>(value: _role, dropdownColor: _onPanel, decoration: _dec('I am a…'),
      items: _roles.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
      onChanged: (v) { if (v != null) { setState(() => _role = v); _scheduleAutosave(); } }),
    const SizedBox(height: 14),
    const Text('EXPERIENCE LEVEL', style: TextStyle(color: _onAccent, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
    const SizedBox(height: 8),
    Wrap(spacing: 8, children: ['Beginner','Intermediate','Advanced','Professional'].map((v) =>
      ChoiceChip(label: Text(v), selected: _experience == v,
        selectedColor: _onAccent.withValues(alpha: .22),
        side: BorderSide(color: _experience == v ? _onAccent : _onBorder),
        onSelected: (_) { setState(() => _experience = v); _scheduleAutosave(); })).toList()),
    const SizedBox(height: 18),
    const Text('SELECT YOUR INTERESTS', style: TextStyle(color: _onAccent, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
    const SizedBox(height: 9),
    LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth > 650 ? 3 : 2;
      return GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: columns, childAspectRatio: 2.8, crossAxisSpacing: 9, mainAxisSpacing: 9,
        children: _interestList.map((item) {
          final selected = _interests.contains(item);
          return InkWell(onTap: () => setState(() {
            if (selected) { _interests.remove(item); } else { _interests.add(item); }
            _scheduleAutosave();
          }), borderRadius: BorderRadius.circular(12), child: AnimatedContainer(duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: selected ? _onAccent.withValues(alpha: .15) : _onBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: selected ? _onAccent : _onBorder)),
            child: Row(children: [
              Icon(selected ? Icons.check_circle : Icons.circle_outlined, size: 16, color: selected ? _onAccent : Colors.white38),
              const SizedBox(width: 7), Expanded(child: Text(item, style: const TextStyle(fontSize: 11), maxLines: 2)),
            ])));
        }).toList());
    }),
    const SizedBox(height: 10),
    Text('${_interests.length} selected', style: const TextStyle(color: Colors.white54, fontSize: 11)),
  ]);

  Widget _workspaceStep() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Your studio, your way.', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
    const SizedBox(height: 7),
    const Text('Choose a comfortable workspace setup. You can refine it anytime.',
      style: TextStyle(color: Colors.white60, height: 1.5)),
    const SizedBox(height: 20),
    _field('Workspace name', _workspace),
    const SizedBox(height: 18),
    const Text('APPEARANCE', style: TextStyle(color: _onAccent, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
    const SizedBox(height: 8),
    Wrap(spacing: 8, children: [
      _choice('Dark','dark',_theme, (v){setState(()=>_theme=v);_scheduleAutosave();}, Icons.dark_mode_outlined),
      _choice('Light','light',_theme, (v)=>setState(()=>_theme=v), Icons.light_mode_outlined),
      _choice('System','system',_theme, (v)=>setState(()=>_theme=v), Icons.settings_suggest_outlined),
    ]),
    const SizedBox(height: 18),
    const Text('WORKSPACE EXPERIENCE', style: TextStyle(color: _onAccent, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
    const SizedBox(height: 8),
    Wrap(spacing: 8, children: ['Beginner','Intermediate','Professional'].map((v) =>
      ChoiceChip(label: Text(v), selected: _workspaceLevel == v,
        selectedColor: _onAccent.withValues(alpha: .22),
        onSelected: (_) { setState(()=>_workspaceLevel=v); _scheduleAutosave(); })).toList()),
    const SizedBox(height: 18),
    const Text('CANVAS DEFAULTS', style: TextStyle(color: _onAccent, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
    const SizedBox(height: 8),
    Row(children: [
      Expanded(child: _field('Width',_width,type:TextInputType.number)),
      const SizedBox(width: 10),
      Expanded(child: _field('Height',_height,type:TextInputType.number)),
      const SizedBox(width: 10),
      SizedBox(width: 92, child: DropdownButtonFormField<String>(value:_unit,dropdownColor:_onPanel,
        decoration:_dec('Unit'),items:['px','in','cm','mm'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),
        onChanged:(v){if(v!=null){setState(()=>_unit=v);_scheduleAutosave();}})),
    ]),
    const SizedBox(height: 18),
    const Text('WORKSPACE ARRANGEMENT', style: TextStyle(color: _onAccent, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
    const SizedBox(height: 8),
    Wrap(spacing: 8, children: [
      _choice('Standard','standard',_layout,(v){setState(()=>_layout=v);_scheduleAutosave();},Icons.dashboard_outlined),
      _choice('Focused','focused',_layout,(v)=>setState(()=>_layout=v),Icons.center_focus_strong),
      _choice('Compact','compact',_layout,(v)=>setState(()=>_layout=v),Icons.view_compact_outlined),
    ]),
  ]);

  Widget _choice(String label,String value,String selected,ValueChanged<String> onTap,IconData icon) =>
    ChoiceChip(avatar: Icon(icon,size:15,color:selected==value?_onAccent:Colors.white60),
      label:Text(label),selected:selected==value,selectedColor:_onAccent.withValues(alpha:.2),
      side:BorderSide(color:selected==value?_onAccent:_onBorder),onSelected:(_)=>onTap(value));

  Widget _welcomeStep() => Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
    const SizedBox(height: 12),
    CircleAvatar(radius: 43, backgroundColor: const Color(0xFF332326),
      backgroundImage: _avatarUrl == null ? null : NetworkImage(_avatarUrl!),
      child: _avatarUrl == null ? const Icon(Icons.person_outline,size:38,color:Colors.white70) : null),
    const SizedBox(height: 20),
    const Text('WELCOME TO LUMINA PIXEL', textAlign: TextAlign.center,
      style: TextStyle(color:_onAccent,fontSize:11,fontWeight:FontWeight.w900,letterSpacing:1.6)),
    const SizedBox(height: 10),
    const Text('Your creative workspace is ready.',textAlign:TextAlign.center,
      style:TextStyle(fontSize:26,fontWeight:FontWeight.w800)),
    const SizedBox(height: 8),
    const Text('Let’s bring your ideas to life.',textAlign:TextAlign.center,
      style:TextStyle(color:Colors.white60,height:1.5)),
    const SizedBox(height: 24),
    Container(width:double.infinity,padding:const EdgeInsets.all(18),
      decoration:BoxDecoration(color:_onBg,borderRadius:BorderRadius.circular(14),border:Border.all(color:_onBorder)),
      child:Column(children:[
        Text('@${_username.text.trim()}',style:const TextStyle(fontSize:17,fontWeight:FontWeight.w800)),
        const SizedBox(height:5),
        Text(_workspace.text.trim(),style:const TextStyle(color:Colors.white60)),
        const SizedBox(height:10),
        Text('${_country ?? ''}  •  ${_experience}',style:const TextStyle(color:Colors.white38,fontSize:11)),
      ])),
    const SizedBox(height:20),
    const Text('Your profile, creative preferences and workspace settings are saved securely to your account.',
      textAlign:TextAlign.center,style:TextStyle(color:Colors.white54,fontSize:12,height:1.5)),
  ]);

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(backgroundColor:_onBg,body:Center(child:CircularProgressIndicator(color:_onAccent)));
    if (_error != null) return Scaffold(backgroundColor:_onBg,body:Center(child:Padding(padding:const EdgeInsets.all(28),
      child:Column(mainAxisSize:MainAxisSize.min,children:[
        const Icon(Icons.cloud_off_outlined,color:_onAccent,size:38),const SizedBox(height:14),
        Text(_error!,textAlign:TextAlign.center,style:const TextStyle(color:Colors.white70)),
        const SizedBox(height:18),FilledButton(onPressed:()=>setState(()=>_loadProfile()),child:const Text('Retry')),
        TextButton(onPressed:()=>_db.auth.signOut(),child:const Text('Sign out')),
      ]))));
    final titles = ['Profile completion','Creative preferences','Workspace configuration','All set'];
    final content = [_profileStep(),_preferencesStep(),_workspaceStep(),_welcomeStep()];
    return Scaffold(backgroundColor:_onBg,body:SafeArea(child:Center(child:ConstrainedBox(
      constraints:const BoxConstraints(maxWidth:760),child:Padding(padding:const EdgeInsets.symmetric(horizontal:22,vertical:18),
      child:Column(children:[
        _progress(),const SizedBox(height:25),
        Expanded(child:Container(width:double.infinity,padding:const EdgeInsets.all(22),
          decoration:BoxDecoration(color:_onPanel,borderRadius:BorderRadius.circular(20),border:Border.all(color:_onBorder)),
          child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            if (_step < 4) Text(titles[_step-1],style:const TextStyle(color:_onAccent,fontSize:10,fontWeight:FontWeight.w800,letterSpacing:1)),
            const SizedBox(height:8),
            Expanded(child:SingleChildScrollView(child:content[(_step-1).clamp(0,3)])),
          ]))),
        const SizedBox(height:16),
        Row(children:[
          if(_step>1) OutlinedButton(onPressed:_saving?null:_back,child:const Text('Back')),
          const Spacer(),
          SizedBox(height:50,child:FilledButton(
            onPressed:_saving?null:(_step==4?_finish:_continue),
            style:FilledButton.styleFrom(backgroundColor:_onAccent,foregroundColor:Colors.white,
              padding:const EdgeInsets.symmetric(horizontal:24)),
            child:_saving?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white))
              :Text(_step==4?'ENTER LUMINA PIXEL':'Continue'),
          )),
        ]),
      ]))))));
  }
}
