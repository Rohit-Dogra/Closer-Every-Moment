import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppState extends ChangeNotifier {
  int tabIndex = 0;
  ThemeMode themeMode = ThemeMode.system;

  static const _kHomeLat = 'anchor_home_lat';
  static const _kHomeLng = 'anchor_home_lng';
  static const _kWorkLat = 'anchor_work_lat';
  static const _kWorkLng = 'anchor_work_lng';

  AppState() {
    _loadAnchors();
  }

  Future<void> _loadAnchors() async {
    final prefs = await SharedPreferences.getInstance();
    homeLat = prefs.getDouble(_kHomeLat);
    homeLng = prefs.getDouble(_kHomeLng);
    workLat = prefs.getDouble(_kWorkLat);
    workLng = prefs.getDouble(_kWorkLng);
    notifyListeners();
  }

  void setTab(int i) {
    tabIndex = i;
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    themeMode = mode;
    notifyListeners();
  }

  /// Home / work anchors for simple geofence hints (lat/lng stored locally + Firestore optional)
  double? homeLat;
  double? homeLng;
  double? workLat;
  double? workLng;

  void setHome(double lat, double lng) async {
    homeLat = lat;
    homeLng = lng;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_kHomeLat, lat);
    await prefs.setDouble(_kHomeLng, lng);
  }

  void setWork(double lat, double lng) async {
    workLat = lat;
    workLng = lng;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_kWorkLat, lat);
    await prefs.setDouble(_kWorkLng, lng);
  }
}
