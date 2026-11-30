import 'package:flutter/material.dart';
import 'api.dart';
import 'theme.dart';

class PostCard extends StatelessWidget {
  final Map<String, dynamic> post;
  final VoidCallback onChanged;
  final void Function(int uid) onOpenUser;

  const PostCard({
    super.key,
    required this.post,
    required this.onChanged,
    required this.onOpenUser,
  });

  int get _id => (post['id'] as num).toInt();
  int get _uid => (post['uid'] as num).toInt();
  bool get _mine => _uid == Api.uid;
  bool get _liked => (post['liked'] == 1 || post['liked'] == true);
  bool get _saved => (post['saved'] == 1 || post['saved'] == true);
  bool get _verified => (post['verified'] == 1 || post['verified'] == true);

  @override
  Widget build(BuildContext context) {
    final name = (post['name'] ?? 'مستخدم').toString();
    final handle = (post['handle'] ?? '').toString();
    final text = (post['text'] ?? '').toString();
    final media = Api.mediaUrl(post['media']?.toString());
    final lc = (post['lc'] as num?)?.toInt() ?? 0;
    final cc = (post['cc'] as num?)?.toInt() ?? 0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: cardBox(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onOpenUser(_uid),
                  child: Row(
                    children: [
                      UserAvatar(name: name, avatar: post['avatar']?.toString()),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                if (_verified) ...[
                                  const SizedBox(width: 5),
                                  const VerifiedBadge(showLabel: true),
                                ],
                              ],
                            ),
                            Text(
                              '@$handle · ${timeAgo(post['ts'])}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).hintColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz_rounded),
                onSelected: (v) async {
                  if (v == 'edit') {
                    await _editPost(context, text);
                  } else if (v == 'delete') {
                    await _deletePost(context);
                  } else if (v == 'report') {
                    await _report(context, 'post', _id);
                  }
                },
                itemBuilder: (_) => _mine
                    ? const [
                        PopupMenuItem(value: 'edit', child: Text('تعديل المنشور')),
                        PopupMenuItem(value: 'delete', child: Text('حذف المنشور')),
                      ]
                    : const [
                        PopupMenuItem(value: 'report', child: Text('إبلاغ عن المنشور')),
                      ],
              ),
            ],
          ),
          if (text.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              text,
              style: const TextStyle(fontSize: 15, height: 1.6),
            ),
          ],
          if (media.isNotEmpty) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => _openImage(context, media),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  media,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 120,
                    alignment: Alignment.center,
                    color: Colors.grey.withAlpha(30),
                    child: const Icon(Icons.broken_image_outlined, size: 32),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Divider(height: 1, color: Theme.of(context).dividerColor.withAlpha(60)),
          const SizedBox(height: 4),
          Row(
            children: [
              _ActionBtn(
                icon: _liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                label: '$lc',
                color: _liked ? PalColors.red : null,
                onTap: () async {
                  try {
                    await Api.toggleLike(_id);
                    onChanged();
                  } catch (e) {
                    if (context.mounted) showMsg(context, errText(e), error: true);
                  }
                },
              ),
              const SizedBox(width: 8),
              _ActionBtn(
                icon: Icons.chat_bubble_outline_rounded,
                label: '$cc',
                onTap: () async {
                  await showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                    ),
                    builder: (_) => CommentsSheet(postId: _id, onOpenUser: onOpenUser),
                  );
                  onChanged();
                },
              ),
              const Spacer(),
              _ActionBtn(
                icon: _saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                label: '',
                color: _saved ? PalColors.green : null,
                onTap: () async {
                  try {
                    await Api.toggleSave(_id);
                    onChanged();
                  } catch (e) {
                    if (context.mounted) showMsg(context, errText(e), error: true);
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openImage(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(10),
        child: Stack(
          children: [
            InteractiveViewer(
              child: Center(child: Image.network(url)),
            ),
            Positioned(
              top: 8,
              left: 8,
              child: IconButton(
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editPost(BuildContext context, String current) async {
    final ctrl = TextEditingController(text: current);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تعديل المنشور'),
          content: TextField(
            controller: ctrl,
            maxLines: 5,
            maxLength: 2000,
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
        await Api.editPost(_id, ctrl.text.trim());
        onChanged();
      } catch (e) {
        if (context.mounted) showMsg(context, errText(e), error: true);
      }
    }
  }

  Future<void> _deletePost(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حذف المنشور؟'),
          content: const Text('هل تريد حذف هذا المنشور نهائياً؟'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: PalColors.red),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      try {
        await Api.deletePost(_id);
        onChanged();
      } catch (e) {
        if (context.mounted) showMsg(context, errText(e), error: true);
      }
    }
  }

  Future<void> _report(BuildContext context, String kind, int target) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إبلاغ عن محتوى'),
          content: TextField(
            controller: ctrl,
            maxLength: 300,
            decoration: const InputDecoration(
              hintText: 'سبب الإبلاغ (مخالفة، إساءة، سبام...)',
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إرسال')),
          ],
        ),
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      try {
        await Api.report(kind, target, ctrl.text.trim());
        if (context.mounted) showMsg(context, 'تم إرسال البلاغ للمراجعة');
      } catch (e) {
        if (context.mounted) showMsg(context, errText(e), error: true);
      }
    }
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  const _ActionBtn({
    required this.icon,
    required this.label,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: color ?? Theme.of(context).hintColor),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: color ?? Theme.of(context).hintColor,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class CommentsSheet extends StatefulWidget {
  final int postId;
  final void Function(int uid) onOpenUser;

  const CommentsSheet({super.key, required this.postId, required this.onOpenUser});

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  List<Map<String, dynamic>> _list = [];
  bool _loading = true;
  bool _sending = false;
  int _replyTo = 0;
  String _replyName = '';
  final _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await Api.getComments(widget.postId);
      if (mounted) setState(() { _list = data; _loading = false; });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showMsg(context, errText(e), error: true);
      }
    }
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await Api.addComment(widget.postId, text, parent: _replyTo);
      _ctrl.clear();
      _replyTo = 0;
      _replyName = '';
      await _load();
    } catch (e) {
      if (mounted) showMsg(context, errText(e), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _buildItem(Map<String, dynamic> c, bool isReply) {
    final id = (c['id'] as num).toInt();
    final uid = (c['uid'] as num).toInt();
    final name = (c['name'] ?? 'مستخدم').toString();
    final replies = _list.where((r) => (r['parent'] as num?)?.toInt() == id).toList();

    return Padding(
      padding: EdgeInsets.only(right: isReply ? 28 : 0, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        widget.onOpenUser(uid);
                      },
                      child: Row(
                        children: [
                          UserAvatar(name: name, avatar: c['avatar']?.toString(), radius: 14),
                          const SizedBox(width: 8),
                          Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      timeAgo(c['ts']),
                      style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor),
                    ),
                    const Spacer(),
                    if (!isReply)
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => setState(() {
                          _replyTo = id;
                          _replyName = name;
                        }),
                        child: const Text('رد', style: TextStyle(fontSize: 12)),
                      ),
                    if (uid == Api.uid)
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 17, color: PalColors.red),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () async {
                          await Api.deleteComment(id);
                          _load();
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Text((c['text'] ?? '').toString(), style: const TextStyle(fontSize: 14, height: 1.5)),
              ],
            ),
          ),
          if (replies.isNotEmpty) ...[
            const SizedBox(height: 6),
            ...replies.map((r) => _buildItem(r, true)),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roots = _list.where((c) => ((c['parent'] as num?)?.toInt() ?? 0) == 0).toList();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.72,
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withAlpha(100),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Text(
                      'التعليقات (${_list.length})',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : roots.isEmpty
                        ? Center(
                            child: Text(
                              'لا توجد تعليقات بعد، كن أول من يعلّق',
                              style: TextStyle(color: Theme.of(context).hintColor),
                            ),
                          )
                        : ListView(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            children: roots.map((c) => _buildItem(c, false)).toList(),
                          ),
              ),
              if (_replyTo > 0)
                Container(
                  color: PalColors.green.withAlpha(25),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: Row(
                    children: [
                      Text('الرد على $_replyName', style: const TextStyle(fontSize: 12, color: PalColors.green)),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => setState(() { _replyTo = 0; _replyName = ''; }),
                        child: const Icon(Icons.close, size: 16, color: PalColors.green),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        maxLength: 500,
                        decoration: const InputDecoration(
                          hintText: 'اكتب تعليقاً...',
                          counterText: '',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _sending ? null : _send,
                      child: _sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.send_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
