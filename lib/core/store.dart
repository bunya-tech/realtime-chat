import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';

/// تخزين محلي بسيط: اسم المستخدم ومعرّف الجهاز.
/// مفيش تسجيل دخول — كل جهاز ليه هوية ثابتة.
class Store {
  static const _kName = 'display_name';
  static const _kDevice = 'device_id';

  static late SharedPreferences _prefs;

  static Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    if ((_prefs.getString(_kDevice) ?? '').isEmpty) {
      await _prefs.setString(_kDevice, _newId());
    }
  }

  static String _newId() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final r = Random.secure();
    return List.generate(16, (_) => chars[r.nextInt(chars.length)]).join();
  }

  static String get deviceId => _prefs.getString(_kDevice) ?? '';

  static String get displayName => _prefs.getString(_kName) ?? '';

  static bool get hasName => displayName.trim().isNotEmpty;

  static Future<void> setDisplayName(String name) =>
      _prefs.setString(_kName, name.trim());
}
