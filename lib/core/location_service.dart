import 'dart:async';
import 'package:geolocator/geolocator.dart';

import 'api.dart';

/// بيبعت موقع الجهاز للمجموعة كل ٢٥ ثانية طول ما المشاركة شغالة.
class LocationService {
  LocationService._();
  static final LocationService instance = LocationService._();

  Timer? _timer;
  StreamSubscription<Position>? _sub;
  Position? _last;

  bool get isSharing => _timer != null;

  /// بيرجع نص خطأ بالعربي، أو null لو تمام.
  static Future<String?> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return 'خدمة الموقع مقفولة في الموبايل. افتحها من الإعدادات.';
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied) {
      return 'من غير إذن الموقع مش هنقدر نشارك مكانك.';
    }
    if (perm == LocationPermission.deniedForever) {
      return 'إذن الموقع مرفوض نهائيًا. افتح إعدادات التطبيق واسمح بالموقع.';
    }
    return null;
  }

  Future<void> start({
    required String groupId,
    required String deviceId,
    required String displayName,
  }) async {
    await stop(groupId: groupId, deviceId: deviceId, removeFromServer: false);
    final first = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    _last = first;
    await _push(groupId, deviceId, displayName);
    _sub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen((p) => _last = p);
    _timer = Timer.periodic(const Duration(seconds: 25), (_) async {
      await _push(groupId, deviceId, displayName);
    });
  }

  Future<void> _push(String groupId, String deviceId, String name) async {
    final p = _last;
    if (p == null) return;
    try {
      await Api.shareLocation(
        groupId: groupId,
        deviceId: deviceId,
        displayName: name,
        lat: p.latitude,
        lon: p.longitude,
      );
    } catch (_) {
      // نحاول تاني في الدورة اللي بعدها
    }
  }

  Future<void> stop({
    required String groupId,
    required String deviceId,
    bool removeFromServer = true,
  }) async {
    _timer?.cancel();
    _timer = null;
    await _sub?.cancel();
    _sub = null;
    if (removeFromServer) {
      try {
        await Api.stopSharing(groupId, deviceId);
      } catch (_) {}
    }
  }
}
