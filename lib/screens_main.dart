import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'api.dart';
import 'post_card.dart';
import 'theme.dart';

class AuthScreen extends StatefulWidget {
  final void Function(Map<String, dynamic> user) onSignedIn;
  const AuthScreen({super.key, required this.onSignedIn});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isLogin = false;
  bool _agree = false;
  bool _busy = false;
  final _name = TextEditingController();
  final _handle = TextEditingController();
  final _city = TextEditingController();

  Future<void> _submit() async {
    final handle = _handle.text.trim().toLowerCase();
    if (handle.isEmpty) {
      showMsg(context, 'أدخل اسم المستخدم', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      Map<String, dynamic> u;
      if (_isLogin) {
        u = await Api.login(handle);
      } else {
        final name = _name.text.trim();
        if (name.isEmpty || !RegExp(r'^[a-z0-9_]{3,20}$').hasMatch(handle)) {
          throw Exception('أدخل الاسم واسم مستخدم إنجليزي (3–20 حرفاً أو أرقاماً)');
        }
        if (!_agree) {
          throw Exception('يرجى الموافقة على سياسة الخصوصية والشروط');
        }
        u = await Api.signup(name, handle, _city.text.trim());
      }
      await Api.setUid((u['id'] as num).toInt());
      widget.onSignedIn(u);
    } catch (e) {
      if (mounted) showMsg(context, errText(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  colors: [PalColors.black, PalColors.greenDark],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
              child: const Column(
                children: [
                  Text(
                    'فلسطين بلس 🇵🇸',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'مجتمع الفلسطينيين من كل أنحاء العالم',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.all(Radius.circular(4)),
                    child: FlagStrip(height: 5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: cardBox(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _TabPill(
                          label: 'حساب جديد',
                          active: !_isLogin,
                          onTap: () => setState(() => _isLogin = false),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _TabPill(
                          label: 'تسجيل الدخول',
                          active: _isLogin,
                          onTap: () => setState(() => _isLogin = true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (!_isLogin) ...[
                    TextField(
                      controller: _name,
                      maxLength: 40,
                      decoration: const InputDecoration(
                        labelText: 'الاسم',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: _handle,
                    maxLength: 20,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'اسم المستخدم (إنجليزي وأرقام)',
                      prefixIcon: Icon(Icons.alternate_email_rounded),
                      counterText: '',
                    ),
                  ),
                  if (!_isLogin) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _city,
                      maxLength: 40,
                      decoration: const InputDecoration(
                        labelText: 'المدينة أو المنطقة (اختياري)',
                        prefixIcon: Icon(Icons.location_on_outlined),
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      value: _agree,
                      onChanged: (v) => setState(() => _agree = v ?? false),
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text(
                        'أوافق على سياسة الخصوصية وألتزم بنشر محتوى لائق وغير تحريضي.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : Text(_isLogin ? 'دخول' : 'انضم الآن'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () async {
                final changed = await showServerUrlDialog(context);
                if (changed && context.mounted) {
                  showMsg(context, 'تم حفظ رابط الخادم');
                }
              },
              icon: const Icon(Icons.dns_outlined, size: 18),
              label: const Text('إعداد رابط خادم Railway'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _TabPill({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? PalColors.green : Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : Theme.of(context).hintColor,
          ),
        ),
      ),
    );
  }
}

class FeedScreen extends StatefulWidget {
  final void Function(int uid) onOpenUser;
  const FeedScreen({super.key, required this.onOpenUser});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  String _mode = 'all';
  List<Map<String, dynamic>> _posts = [];
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = ''; });
    try {
      final list = await Api.getPosts(mode: _mode == 'follow' ? 'follow' : '');
      if (mounted) setState(() { _posts = list; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = errText(e); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: _TabPill(
                  label: 'اكتشف الجديد',
                  active: _mode == 'all',
                  onTap: () { _mode = 'all'; _load(); },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TabPill(
                  label: 'متابَعون',
                  active: _mode == 'follow',
                  onTap: () { _mode = 'follow'; _load(); },
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error.isNotEmpty
                    ? ListView(
                        children: [
                          const SizedBox(height: 80),
                          Center(child: Text(_error, style: const TextStyle(color: PalColors.red))),
                          const SizedBox(height: 10),
                          Center(child: FilledButton(onPressed: _load, child: const Text('إعادة المحاولة'))),
                        ],
                      )
                    : _posts.isEmpty
                        ? ListView(
                            children: [
                              const SizedBox(height: 90),
                              Icon(Icons.article_outlined, size: 52, color: Theme.of(context).hintColor),
                              const SizedBox(height: 10),
                              Center(
                                child: Text(
                                  'لا توجد منشورات بعد',
                                  style: TextStyle(color: Theme.of(context).hintColor),
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.only(bottom: 24),
                            itemCount: _posts.length,
                            itemBuilder: (_, i) => PostCard(
                              post: _posts[i],
                              onChanged: _load,
                              onOpenUser: widget.onOpenUser,
                            ),
                          ),
          ),
        ),
      ],
    );
  }
}

class ExploreScreen extends StatefulWidget {
  final void Function(int uid) onOpenUser;
  const ExploreScreen({super.key, required this.onOpenUser});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _q = TextEditingController();
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _posts = [];
  bool _loading = true;
  bool _savedOnly = false;

  @override
  void initState() {
    super.initState();
    _search();
  }

  Future<void> _search() async {
    setState(() => _loading = true);
    try {
      final q = _q.text.trim();
      if (_savedOnly) {
        _users = [];
        _posts = await Api.getPosts(mode: 'saved');
      } else if (q.isEmpty) {
        _users = [];
        _posts = await Api.getPosts();
      } else {
        _users = await Api.searchUsers(q);
        _posts = await Api.getPosts(mode: 'search', s: q);
      }
    } catch (e) {
      if (mounted) showMsg(context, errText(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _q,
                  onSubmitted: (_) => _search(),
                  decoration: InputDecoration(
                    hintText: 'ابحث عن مستخدمين أو منشورات...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () { _savedOnly = false; _search(); },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'المحفوظات',
                style: IconButton.styleFrom(
                  backgroundColor: _savedOnly ? PalColors.green : null,
                  foregroundColor: _savedOnly ? Colors.white : null,
                ),
                icon: const Icon(Icons.bookmark_rounded),
                onPressed: () {
                  _savedOnly = !_savedOnly;
                  _search();
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    if (_savedOnly)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        child: Text('المنشورات المحفوظة', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ..._users.map((u) => Container(
                          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: cardBox(context),
                          child: ListTile(
                            onTap: () => widget.onOpenUser((u['id'] as num).toInt()),
                            leading: UserAvatar(
                              name: (u['name'] ?? '').toString(),
                              avatar: u['avatar']?.toString(),
                            ),
                            title: Row(
                              children: [
                                Text((u['name'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                                if (u['verified'] == 1) ...[
                                  const SizedBox(width: 4),
                                  const VerifiedBadge(),
                                ],
                              ],
                            ),
                            subtitle: Text('@${u['handle'] ?? ''}'),
                          ),
                        )),
                    if (_posts.isEmpty && _users.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 80),
                        child: Center(
                          child: Text('لا توجد نتائج', style: TextStyle(color: Theme.of(context).hintColor)),
                        ),
                      ),
                    ..._posts.map((p) => PostCard(
                          post: p,
                          onChanged: _search,
                          onOpenUser: widget.onOpenUser,
                        )),
                  ],
                ),
        ),
      ],
    );
  }
}

class ComposeScreen extends StatefulWidget {
  final VoidCallback onPublished;
  const ComposeScreen({super.key, required this.onPublished});

  @override
  State<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends State<ComposeScreen> {
  final _text = TextEditingController();
  XFile? _picked;
  bool _busy = false;

  Future<void> _pickImage() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 82);
    if (f != null && mounted) setState(() => _picked = f);
  }

  Future<void> _publish() async {
    final t = _text.text.trim();
    if (t.isEmpty && _picked == null) {
      showMsg(context, 'اكتب شيئاً أو اختر صورة أولاً', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      String mediaUrl = '';
      String mtype = '';
      if (_picked != null) {
        mediaUrl = await Api.uploadFile(_picked!.path);
        mtype = 'image';
      }
      await Api.createPost(t, media: mediaUrl, mtype: mtype);
      _text.clear();
      setState(() => _picked = null);
      if (mounted) showMsg(context, 'تم نشر منشورك بنجاح');
      widget.onPublished();
    } catch (e) {
      if (mounted) showMsg(context, errText(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: cardBox(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'منشور جديد',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _text,
                maxLines: 6,
                maxLength: 2000,
                decoration: const InputDecoration(
                  hintText: 'بماذا تفكر اليوم؟ شارك مجتمع فلسطين بلس...',
                ),
              ),
              const SizedBox(height: 10),
              if (_picked != null) ...[
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(
                        File(_picked!.path),
                        width: double.infinity,
                        height: 220,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: IconButton(
                        style: IconButton.styleFrom(backgroundColor: Colors.black54),
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => setState(() => _picked = null),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _pickImage,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('إرفاق صورة'),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: _busy ? null : _publish,
                    icon: _busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.send_rounded, size: 18),
                    label: Text(_busy ? 'جارٍ النشر...' : 'نشر'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
