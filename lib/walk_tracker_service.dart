import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

/// Bridges the Flutter Walk Tracker UI to the native Android foreground service
/// (`WalkTrackerService`) so GPS tracking and the Play/Pause notification
/// continue running when backgrounded or when the screen is off.
class WalkTrackerService extends ChangeNotifier {
  WalkTrackerService._();

  static final WalkTrackerService instance = WalkTrackerService._();
  static const MethodChannel _channel = MethodChannel('daily_tail/walk_tracker');

  bool _initialized = false;

  bool hasActiveWalk = false;
  bool isWalking = false;
  String petName = '';
  int secondsWalked = 0;
  double distanceKm = 0.0;
  double currentSpeedKmh = 0.0;
  double? accuracyMeters;
  final List<LatLng> routePoints = [];

  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> init() async {
    if (!isSupported) return;
    if (!_initialized) {
      _initialized = true;
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'onWalkState') {
          _applyState(call.arguments);
        }
      });
    }
    await syncState();
  }

  Future<void> syncState() async {
    if (!isSupported) return;
    try {
      final raw = await _channel.invokeMethod<dynamic>('getWalkState');
      _applyState(raw);
    } catch (_) {}
  }

  Future<void> startOrResume(String pet) async {
    if (!isSupported) return;
    await init();
    try {
      if (hasActiveWalk && !isWalking) {
        await _channel.invokeMethod<void>('resumeWalk');
      } else {
        await _channel.invokeMethod<void>('startWalk', {'petName': pet});
      }
      await syncState();
    } catch (_) {}
  }

  Future<void> pause() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('pauseWalk');
      await syncState();
    } catch (_) {}
  }

  Future<void> finish() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('finishWalk');
    } catch (_) {}
    hasActiveWalk = false;
    isWalking = false;
    petName = '';
    secondsWalked = 0;
    distanceKm = 0.0;
    currentSpeedKmh = 0.0;
    accuracyMeters = null;
    routePoints.clear();
    notifyListeners();
  }

  void _applyState(dynamic raw) {
    if (raw is! Map) return;
    hasActiveWalk = raw['hasActiveWalk'] == true;
    isWalking = raw['isWalking'] == true;
    petName = raw['petName']?.toString() ?? '';
    secondsWalked = (raw['secondsWalked'] as num?)?.toInt() ?? 0;
    distanceKm = (raw['distanceKm'] as num?)?.toDouble() ?? 0.0;
    currentSpeedKmh = (raw['currentSpeedKmh'] as num?)?.toDouble() ?? 0.0;
    accuracyMeters = (raw['accuracyMeters'] as num?)?.toDouble();

    final rawPoints = raw['points'];
    routePoints.clear();
    if (rawPoints is List) {
      for (final item in rawPoints) {
        if (item is Map) {
          final lat = (item['lat'] as num?)?.toDouble();
          final lng = (item['lng'] as num?)?.toDouble();
          if (lat != null && lng != null) {
            routePoints.add(LatLng(lat, lng));
          }
        }
      }
    }
    notifyListeners();
  }
}
