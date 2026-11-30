import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'api.dart';
import 'post_card.dart';
import 'theme.dart';

class NotificationsScreen extends StatefulWidget {
  final void Function(int uid) onOpenUser;
  final void Function(int pid) onOpenPost;
  final VoidCallback onRead;

  const NotificationsScreen({
    super.key,
    required this.onOpenUser,
    required this.onOpenPost,
    required this.onRead,
  });

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, dynamic>> _list = [];
  bool _loading = true;

  static const _labels = {
    'like': 'أعجب بمنشورك',
    'comment': 'علّق على منشورك',
    'reply': 'ردّ على تعليقك',
    'follow': 'بدأ بمتابعتك',
    'vok': 'وافقت الإدارة على توثيق حسابك ✓',
    'vno': 'رُفض طلب التوثيق، راجع السبب في ملفك',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await Api.getNotifs();
      await Api.markNotifsRead();
      widget.onRead();
      if (mounted) setState(() { _list = list; _loading = false; });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showMsg(context, errText(e), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _list.isEmpty
              ? ListView(
                  children: [
                    const SizedBox(height: 90),
                    Icon(Icons.notifications_none_rounded, size: 52, color: Theme.of(context).hintColor),
                    const SizedBox(height: 10),
                    Center(child: Text('لا توجد إشعارات', style: TextStyle(color: Theme.of(context).hintColor))),
                  ],
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: _list.length,
                  itemBuilder: (_, i) {
                    final n = _list[i];
                    final type = (n['type'] ?? '').toString();
                    final pid = (n['pid'] as num?)?.toInt() ?? 0;
                    final from = (n['from_'] as num?)?.toInt() ?? 0;
                    final seen = n['seen'] == 1;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: cardBox(context).copyWith(
                        border: Border.all(
                          color: seen ? Theme.of(context).dividerColor.withAlpha(70) : PalColors.green,
                        ),
                      ),
                      child: ListTile(
                        onTap: () {
                          if (pid > 0) {
                            widget.onOpenPost(pid);
                          } else if (from > 0) {
                            widget.onOpenUser(from);
                          }
                        },
                        leading: UserAvatar(
                          name: (n['name'] ?? '').toString(),
                          avatar: n['avatar']?.toString(),
                        ),
                        title: RichText(
                          text: TextSpan(
                            style: DefaultTextStyle.of(context).style.copyWith(fontSize: 14),
                            children: [
                              TextSpan(
                                text: '${n['name'] ?? ''} ',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              TextSpan(text: _labels[type] ?? type),
                            ],
                          ),
                        ),
                        subtitle: Text(timeAgo(n['ts']), style: const TextStyle(fontSize: 12)),
                      ),
                    );
                  },
                ),
    );
  }
}

class ProfileScreen extends StatefulWidget {
  final int userId;
  final bool standalone;
  final VoidCallback? onLogout;
  final VoidCallback? onToggleTheme;
  final VoidCallback? onOpenAdmin;
  final void Function(int uid) onOpenUser;

  const ProfileScreen({
    super.key,
    required this.userId,
    this.standalone = false,
    this.onLogout,
    this.onToggleTheme,
    this.onOpenAdmin,
    required this.onOpenUser,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;

  bool get _own => widget.userId == Api.uid;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final d = await Api.getProfile(widget.userId);
      if (mounted) setState(() { _data = d; _loading = false; });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showMsg(context, errText(e), error: true);
      }
    }
  }

  Future<void> _pickAndUpload(String field) async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 82);
    if (f == null) return;
    try {
      final url = await Api.uploadFile(f.path);
      await Api.updateUser(Api.uid, {field: url});
      if (mounted) showMsg(context, 'تم التحديث بنجاح');
      _load();
    } catch (e) {
      if (mounted) showMsg(context, errText(e), error: true);
    }
  }

  Future<void> _editProfile(Map<String, dynamic> u) async {
    final name = TextEditingController(text: (u['name'] ?? '').toString());
    final bio = TextEditingController(text: (u['bio'] ?? '').toString());
    final city = TextEditingController(text: (u['city'] ?? '').toString());
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تعديل الملف الشخصي'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: name, maxLength: 40, decoration: const InputDecoration(labelText: 'الاسم')),
                const SizedBox(height: 8),
                TextField(controller: city, maxLength: 40, decoration: const InputDecoration(labelText: 'المدينة')),
                const SizedBox(height: 8),
                TextField(controller: bio, maxLines: 3, maxLength: 200, decoration: const InputDecoration(labelText: 'نبذة تعريفية')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (ok == true) {
      try {
        await Api.updateUser(Api.uid, {
          'name': name.text.trim(),
          'city': city.text.trim(),
          'bio': bio.text.trim(),
        });
        _load();
      } catch (e) {
        if (mounted) showMsg(context, errText(e), error: true);
      }
    }
  }

  Future<void> _requestVerify() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('طلب توثيق الحساب'),
          content: TextField(
            controller: ctrl,
            maxLines: 4,
            maxLength: 600,
            decoration: const InputDecoration(
              hintText: 'اذكر ما يثبت انتماءك (عائلتك ومدينتك الأصلية أو رابط حساب موثّق). لا ترسل أرقام هوية.',
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إرسال')),
          ],
        ),
      ),
    );
    if (ok == true && ctrl.text.trim().length >= 10) {
      try {
        await Api.requestVerify(ctrl.text.trim());
        if (mounted) showMsg(context, 'أُرسل طلب التوثيق للمراجعة');
        _load();
      } catch (e) {
        if (mounted) showMsg(context, errText(e), error: true);
      }
    }
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_data == null) {
      return Center(
        child: FilledButton(onPressed: _load, child: const Text('إعادة المحاولة')),
      );
    }

    final u = Map<String, dynamic>.from(_data!['u']);
    final posts = List<Map<String, dynamic>>.from(_data!['list'] ?? []);
    final fo = (_data!['fo'] as num?)?.toInt() ?? 0;
    final fg = (_data!['fg'] as num?)?.toInt() ?? 0;
    final isF = _data!['isF'] == true;
    final verified = u['verified'] == 1;
    final isAdmin = u['isAdmin'] == 1;
    final coverUrl = Api.mediaUrl(u['cover']?.toString());
    final vstatus = (u['vstatus'] ?? '').toString();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                height: 120,
                width: double.infinity,
                decoration: coverUrl.isNotEmpty
                    ? BoxDecoration(
                        image: DecorationImage(image: NetworkImage(coverUrl), fit: BoxFit.cover),
                      )
                    : const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.black, PalColors.green, PalColors.red],
                        ),
                      ),
              ),
              Positioned(
                bottom: -36,
                right: 18,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    shape: BoxShape.circle,
                  ),
                  child: UserAvatar(
                    name: (u['name'] ?? '').toString(),
                    avatar: u['avatar']?.toString(),
                    radius: 38,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 44),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            padding: const EdgeInsets.all(16),
            decoration: cardBox(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  (u['name'] ?? '').toString(),
                                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                                ),
                              ),
                              if (verified) ...[
                                const SizedBox(width: 6),
                                const VerifiedBadge(showLabel: true),
                              ],
                            ],
                          ),
                          Text(
                            '@${u['handle'] ?? ''}${(u['city'] ?? '').toString().isNotEmpty ? ' · ${u['city']}' : ''}',
                            style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    if (!_own)
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: isF ? Colors.grey : PalColors.green,
                        ),
                        onPressed: () async {
                          await Api.toggleFollow(widget.userId);
                          _load();
                        },
                        child: Text(isF ? 'إلغاء المتابعة' : 'متابعة'),
                      ),
                  ],
                ),
                if ((u['bio'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text((u['bio'] ?? '').toString(), style: const TextStyle(height: 1.5)),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    _StatBox(label: 'متابِع', value: '$fo'),
                    const SizedBox(width: 8),
                    _StatBox(label: 'يتابع', value: '$fg'),
                    const SizedBox(width: 8),
                    _StatBox(label: 'منشور', value: '${posts.length}'),
                  ],
                ),
                const SizedBox(height: 12),
                if (_own) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _editProfile(u),
                        icon: const Icon(Icons.edit_outlined, size: 17),
                        label: const Text('تعديل'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _pickAndUpload('avatar'),
                        icon: const Icon(Icons.face_outlined, size: 17),
                        label: const Text('الصورة'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _pickAndUpload('cover'),
                        icon: const Icon(Icons.panorama_outlined, size: 17),
                        label: const Text('الغلاف'),
                      ),
                      if (!verified && vstatus != 'pending')
                        OutlinedButton.icon(
                          onPressed: _requestVerify,
                          icon: const Icon(Icons.verified_outlined, size: 17),
                          label: const Text('طلب توثيق'),
                        ),
                      if (isAdmin && widget.onOpenAdmin != null)
                        FilledButton.icon(
                          onPressed: widget.onOpenAdmin,
                          icon: const Icon(Icons.admin_panel_settings_outlined, size: 17),
                          label: const Text('الإدارة'),
                        ),
                    ],
                  ),
                  if (vstatus == 'pending')
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text('حالة التوثيق: قيد المراجعة', style: TextStyle(fontSize: 12, color: PalColors.green)),
                    ),
                  if (vstatus == 'no' && (u['vreason'] ?? '').toString().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('رُفض التوثيق: ${u['vreason']}', style: const TextStyle(fontSize: 12, color: PalColors.red)),
                    ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (widget.onToggleTheme != null)
                        TextButton.icon(
                          onPressed: widget.onToggleTheme,
                          icon: const Icon(Icons.brightness_6_outlined, size: 18),
                          label: const Text('المظهر'),
                        ),
                      TextButton.icon(
                        onPressed: () => showServerUrlDialog(context),
                        icon: const Icon(Icons.dns_outlined, size: 18),
                        label: const Text('السيرفر'),
                      ),
                      const Spacer(),
                      if (widget.onLogout != null)
                        TextButton.icon(
                          style: TextButton.styleFrom(foregroundColor: PalColors.red),
                          onPressed: widget.onLogout,
                          icon: const Icon(Icons.logout_rounded, size: 18),
                          label: const Text('خروج'),
                        ),
                    ],
                  ),
                ] else ...[
                  Row(
                    children: [
                      TextButton.icon(
                        style: TextButton.styleFrom(foregroundColor: PalColors.red),
                        onPressed: () async {
                          await Api.blockUser(widget.userId);
                          if (mounted) {
                            showMsg(context, 'تم حظر المستخدم');
                            if (widget.standalone) Navigator.pop(context);
                          }
                        },
                        icon: const Icon(Icons.block_rounded, size: 17),
                        label: const Text('حظر'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          ...posts.map((p) => PostCard(
                post: p,
                onChanged: _load,
                onOpenUser: widget.onOpenUser,
              )),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.standalone) return _buildBody();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('الملف الشخصي')),
        body: _buildBody(),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  const _StatBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            Text(label, style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
          ],
        ),
      ),
    );
  }
}

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  List<Map<String, dynamic>> _pend = [];
  List<Map<String, dynamic>> _reps = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final d = await Api.getAdmin();
      if (mounted) {
        setState(() {
          _pend = List<Map<String, dynamic>>.from(d['pend'] ?? []);
          _reps = List<Map<String, dynamic>>.from(d['reps'] ?? []);
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showMsg(context, errText(e), error: true);
      }
    }
  }

  Future<void> _reject(int uid) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('سبب رفض التوثيق'),
          content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'اكتب السبب...')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('رفض')),
          ],
        ),
      ),
    );
    if (ok == true) {
      await Api.decideVerify(uid, false, reason: ctrl.text.trim());
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('لوحة الإدارة')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    Text('طلبات التوثيق (${_pend.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    if (_pend.isEmpty)
                      const Padding(padding: EdgeInsets.all(12), child: Text('لا توجد طلبات توثيق.')),
                    ..._pend.map((u) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: cardBox(context),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${u['name']} (@${u['handle']})', style: const TextStyle(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              Text((u['vreq'] ?? '').toString()),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  FilledButton(
                                    onPressed: () async {
                                      await Api.decideVerify((u['id'] as num).toInt(), true);
                                      _load();
                                    },
                                    child: const Text('قبول'),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton(
                                    onPressed: () => _reject((u['id'] as num).toInt()),
                                    child: const Text('رفض'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        )),
                    const SizedBox(height: 16),
                    Text('البلاغات (${_reps.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    if (_reps.isEmpty)
                      const Padding(padding: EdgeInsets.all(12), child: Text('لا توجد بلاغات.')),
                    ..._reps.map((r) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: cardBox(context),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${r['kind']}: ${r['reason']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  FilledButton(
                                    style: FilledButton.styleFrom(backgroundColor: PalColors.red),
                                    onPressed: () async {
                                      await Api.handleReport((r['id'] as num).toInt(), 'hide');
                                      _load();
                                    },
                                    child: const Text('إخفاء المحتوى'),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton(
                                    onPressed: () async {
                                      await Api.handleReport((r['id'] as num).toInt(), 'ignore');
                                      _load();
                                    },
                                    child: const Text('تجاهل'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        )),
                  ],
                ),
              ),
      ),
    );
  }
}

class SinglePostScreen extends StatefulWidget {
  final int postId;
  final void Function(int uid) onOpenUser;
  const SinglePostScreen({super.key, required this.postId, required this.onOpenUser});

  @override
  State<SinglePostScreen> createState() => _SinglePostScreenState();
}

class _SinglePostScreenState extends State<SinglePostScreen> {
  Map<String, dynamic>? _post;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await Api.getPosts(mode: 'one', id: widget.postId);
      if (mounted) {
        setState(() {
          _post = list.isNotEmpty ? list.first : null;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('المنشور')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _post == null
                ? const Center(child: Text('المنشور غير متاح'))
                : ListView(
                    children: [
                      PostCard(
                        post: _post!,
                        onChanged: _load,
                        onOpenUser: widget.onOpenUser,
                      ),
                    ],
                  ),
      ),
    );
  }
}
