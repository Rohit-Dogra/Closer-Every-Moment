import 'package:flutter/foundation.dart';

class AppState extends ChangeNotifier {
  int tabIndex = 0;

  void setTab(int i) {
    tabIndex = i;
    notifyListeners();
  }

  /// Home / work anchors for simple geofence hints (lat/lng stored locally + Firestore optional)
  double? homeLat;
  double? homeLng;
  double? workLat;
  double? workLng;

  void setHome(double lat, double lng) {
    homeLat = lat;
    homeLng = lng;
    notifyListeners();
  }

  void setWork(double lat, double lng) {
    workLat = lat;
    workLng = lng;
    notifyListeners();
  }
}
