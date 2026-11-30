import 'package:flutter/material.dart';
import 'api.dart';

class PalColors {
  static const green = Color(0xFF0A7A3D);
  static const greenDark = Color(0xFF065A2B);
  static const red = Color(0xFFD62828);
  static const black = Color(0xFF111512);
  static const lightBg = Color(0xFFF3F6F3);
  static const lightCard = Color(0xFFFFFFFF);
  static const lightBorder = Color(0xFFE0E7E1);
  static const darkBg = Color(0xFF0C110E);
  static const darkCard = Color(0xFF151D18);
  static const darkBorder = Color(0xFF25322A);
}

ThemeData buildTheme(bool dark) {
  final bg = dark ? PalColors.darkBg : PalColors.lightBg;
  final card = dark ? PalColors.darkCard : PalColors.lightCard;
  final border = dark ? PalColors.darkBorder : PalColors.lightBorder;
  final fg = dark ? const Color(0xFFF1F5F2) : const Color(0xFF121814);

  return ThemeData(
    useMaterial3: true,
    brightness: dark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: PalColors.green,
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: PalColors.green,
      secondary: PalColors.red,
      surface: card,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: card,
      foregroundColor: fg,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: bg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: PalColors.green, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: PalColors.green,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
  );
}

String timeAgo(dynamic ts) {
  final ms = (ts is num) ? ts.toInt() : int.tryParse('$ts') ?? 0;
  final s = (DateTime.now().millisecondsSinceEpoch - ms) ~/ 1000;
  if (s < 60) return 'الآن';
  if (s < 3600) return 'منذ ${s ~/ 60} د';
  if (s < 86400) return 'منذ ${s ~/ 3600} س';
  return 'منذ ${s ~/ 86400} يوم';
}

String errText(Object e) => e.toString().replaceFirst('Exception: ', '');

void showMsg(BuildContext ctx, String msg, {bool error = false}) {
  if (!ctx.mounted) return;
  ScaffoldMessenger.of(ctx).showSnackBar(
    SnackBar(
      content: Text(msg),
      backgroundColor: error ? PalColors.red : PalColors.green,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

class FlagStrip extends StatelessWidget {
  final double height;
  const FlagStrip({super.key, this.height = 4});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Row(
        children: const [
          Expanded(child: ColoredBox(color: Colors.black)),
          Expanded(child: ColoredBox(color: Colors.white)),
          Expanded(child: ColoredBox(color: PalColors.green)),
          Expanded(child: ColoredBox(color: PalColors.red)),
        ],
      ),
    );
  }
}

class AppLogo extends StatelessWidget {
  const AppLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: const LinearGradient(
              colors: [PalColors.green, PalColors.black],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
          ),
          alignment: Alignment.center,
          child: const Text(
            'P+',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          'فلسطين ',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: PalColors.green,
          ),
        ),
        const Text(
          'بلس',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: PalColors.red,
          ),
        ),
      ],
    );
  }
}

class UserAvatar extends StatelessWidget {
  final String name;
  final String? avatar;
  final double radius;
  const UserAvatar({
    super.key,
    required this.name,
    this.avatar,
    this.radius = 21,
  });

  @override
  Widget build(BuildContext context) {
    final url = Api.mediaUrl(avatar);
    final letter = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '؟';
    return CircleAvatar(
      radius: radius,
      backgroundColor: PalColors.green,
      backgroundImage: url.isNotEmpty ? NetworkImage(url) : null,
      child: url.isEmpty
          ? Text(
              letter,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: radius * 0.78,
              ),
            )
          : null,
    );
  }
}

class VerifiedBadge extends StatelessWidget {
  final bool showLabel;
  const VerifiedBadge({super.key, this.showLabel = false});

  @override
  Widget build(BuildContext context) {
    if (!showLabel) {
      return const Icon(Icons.verified_rounded, color: PalColors.green, size: 17);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: PalColors.green.withAlpha(30),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_rounded, color: PalColors.green, size: 14),
          SizedBox(width: 3),
          Text(
            'موثّق',
            style: TextStyle(
              color: PalColors.green,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

BoxDecoration cardBox(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    color: dark ? PalColors.darkCard : PalColors.lightCard,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(
      color: dark ? PalColors.darkBorder : PalColors.lightBorder,
    ),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withAlpha(dark ? 40 : 12),
        blurRadius: 10,
        offset: const Offset(0, 3),
      ),
    ],
  );
}

Future<bool> showServerUrlDialog(BuildContext context) async {
  final ctrl = TextEditingController(text: Api.baseUrl);
  bool testing = false;
  String status = '';

  final saved = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('رابط خادم Railway'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'أدخل رابط مشروعك على Railway لربط التطبيق بقاعدة البيانات:',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  hintText: 'https://your-app.up.railway.app',
                  prefixIcon: Icon(Icons.link_rounded),
                ),
              ),
              if (status.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  status,
                  style: TextStyle(
                    fontSize: 12,
                    color: status.contains('متصل') ? PalColors.green : PalColors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: testing
                  ? null
                  : () async {
                      setS(() {
                        testing = true;
                        status = 'جارٍ فحص الاتصال...';
                      });
                      await Api.setServerUrl(ctrl.text);
                      final ok = await Api.ping();
                      setS(() {
                        testing = false;
                        status = ok ? 'متصل بالخادم بنجاح' : 'تعذّر الاتصال، تأكد من الرابط';
                      });
                    },
              child: const Text('فحص'),
            ),
            FilledButton(
              onPressed: () async {
                await Api.setServerUrl(ctrl.text);
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    ),
  );
  return saved == true;
}
