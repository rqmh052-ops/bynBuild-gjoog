import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'screens_account.dart';
import 'screens_main.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PalestinePlusApp());
}

class PalestinePlusApp extends StatefulWidget {
  const PalestinePlusApp({super.key});

  @override
  State<PalestinePlusApp> createState() => _PalestinePlusAppState();
}

class _PalestinePlusAppState extends State<PalestinePlusApp> {
  bool _ready = false;
  bool _dark = false;
  Map<String, dynamic>? _me;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final sp = await SharedPreferences.getInstance();
    _dark = sp.getBool('dark_mode') ?? false;
    await Api.loadSaved();
    if (Api.uid > 0) {
      try {
        _me = await Api.getUser(Api.uid);
      } catch (_) {
        // نبقي المستخدم مسجلاً لو الخادم غير متصل مؤقتاً
        _me = {'id': Api.uid, 'name': 'مستخدم', 'handle': ''};
      }
    }
    if (mounted) setState(() => _ready = true);
  }

  Future<void> _toggleTheme() async {
    setState(() => _dark = !_dark);
    final sp = await SharedPreferences.getInstance();
    await sp.setBool('dark_mode', _dark);
  }

  Future<void> _logout() async {
    await Api.setUid(0);
    if (mounted) setState(() => _me = null);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'فلسطين بلس',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(_dark),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: !_ready
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _me == null
              ? AuthScreen(onSignedIn: (u) => setState(() => _me = u))
              : HomeShell(
                  me: _me!,
                  onToggleTheme: _toggleTheme,
                  onLogout: _logout,
                ),
    );
  }
}

class HomeShell extends StatefulWidget {
  final Map<String, dynamic> me;
  final VoidCallback onToggleTheme;
  final VoidCallback onLogout;

  const HomeShell({
    super.key,
    required this.me,
    required this.onToggleTheme,
    required this.onLogout,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _refreshBadge();
  }

  Future<void> _refreshBadge() async {
    try {
      final n = await Api.getNotifCount();
      if (mounted) setState(() => _unread = n);
    } catch (_) {}
  }

  void _openUser(int uid) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          userId: uid,
          standalone: true,
          onOpenUser: _openUser,
        ),
      ),
    );
  }

  void _openPost(int pid) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SinglePostScreen(postId: pid, onOpenUser: _openUser),
      ),
    );
  }

  void _openAdmin() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.me['isAdmin'] == 1;
    final pages = [
      FeedScreen(onOpenUser: _openUser),
      ExploreScreen(onOpenUser: _openUser),
      ComposeScreen(onPublished: () => setState(() => _tab = 0)),
      NotificationsScreen(
        onOpenUser: _openUser,
        onOpenPost: _openPost,
        onRead: () => setState(() => _unread = 0),
      ),
      ProfileScreen(
        userId: Api.uid,
        onLogout: widget.onLogout,
        onToggleTheme: widget.onToggleTheme,
        onOpenAdmin: isAdmin ? _openAdmin : null,
        onOpenUser: _openUser,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const AppLogo(),
        actions: [
          if (isAdmin)
            IconButton(
              tooltip: 'الإدارة',
              icon: const Icon(Icons.admin_panel_settings_outlined),
              onPressed: _openAdmin,
            ),
          IconButton(
            tooltip: 'تبديل المظهر',
            icon: const Icon(Icons.brightness_6_outlined),
            onPressed: widget.onToggleTheme,
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(4),
          child: FlagStrip(height: 4),
        ),
      ),
      body: pages[_tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          setState(() => _tab = i);
          if (i != 3) _refreshBadge();
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: PalColors.green),
            label: 'الرئيسية',
          ),
          const NavigationDestination(
            icon: Icon(Icons.search_rounded),
            selectedIcon: Icon(Icons.search_rounded, color: PalColors.green),
            label: 'اكتشف',
          ),
          const NavigationDestination(
            icon: CircleAvatar(
              radius: 18,
              backgroundColor: PalColors.green,
              child: Icon(Icons.add_rounded, color: Colors.white),
            ),
            label: 'نشر',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _unread > 0,
              label: Text('$_unread'),
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: _unread > 0,
              label: Text('$_unread'),
              child: const Icon(Icons.notifications_rounded, color: PalColors.green),
            ),
            label: 'الإشعارات',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded, color: PalColors.green),
            label: 'حسابي',
          ),
        ],
      ),
    );
  }
}
