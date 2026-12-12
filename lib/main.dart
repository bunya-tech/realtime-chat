import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config.dart';
import 'core/notifications.dart';
import 'core/store.dart';
import 'core/theme.dart';
import 'screens/groups_screen.dart';
import 'screens/name_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseKey,
  );
  await Store.load();
  await Notifications.init();
  runApp(const BunyaChatApp());
}

class BunyaChatApp extends StatelessWidget {
  const BunyaChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: bunyaTheme(),
      home: Store.hasName ? const GroupsScreen() : const NameScreen(),
    );
  }
}

/// يفتح التطبيق على شاشة المجموعات بعد إدخال الاسم.
void goHome(BuildContext context) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const GroupsScreen()),
    (route) => false,
  );
}

/// تنسيق الوقت بالعربي: ٣:٤٥ م
String formatTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour < 12 ? 'ص' : 'م'}';
}

/// «اليوم» / «أمس» / التاريخ.
String formatDay(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final that = DateTime(d.year, d.month, d.day);
  final diff = today.difference(that).inDays;
  if (diff == 0) return 'اليوم';
  if (diff == 1) return 'أمس';
  return '${d.day}/${d.month}/${d.year}';
}

/// إظهار رسالة خطأ موحّدة بالعربي.
void showError(BuildContext context, Object e) {
  final text = e.toString();
  String msg = 'حصلت مشكلة، جرّب تاني.';
  if (text.contains('SocketException') || text.contains('Failed host lookup')) {
    msg = 'مفيش نت. اتأكد من الاتصال وجرّب تاني.';
  } else if (text.contains('duplicate key')) {
    msg = 'الكود ده مستخدم بالفعل، جرّب تاني.';
  }
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(msg)),
  );
}
