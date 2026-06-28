import 'package:flutter/foundation.dart';

class CoupleProvider extends ChangeNotifier {
  Map<String, dynamic>? couple;
  Map<String, dynamic>? partners;

  void setCouple(Map<String, dynamic>? c, {Map<String, dynamic>? p}) {
    couple = c;
    partners = p;
    notifyListeners();
  }

  String? get linkCode => couple?['link_code'] as String?;
  int? get coupleId => couple?['id'] as int?;
}
