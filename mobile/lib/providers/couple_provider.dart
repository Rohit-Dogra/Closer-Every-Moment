import 'package:flutter/foundation.dart';

import '../services/api_service.dart';

class CoupleProvider extends ChangeNotifier {
  Map<String, dynamic>? couple;
  Map<String, dynamic>? partners;

  bool get isLinked {
    final two = partners?['two'];
    return two != null && couple?['partner_two_user_id'] != null;
  }

  String? partnerDisplayName(String? myFirebaseUid) {
    if (!isLinked || myFirebaseUid == null) return null;
    final one = partners?['one'] as Map<String, dynamic>?;
    final two = partners?['two'] as Map<String, dynamic>?;
    final u1 = one?['firebase_uid']?.toString();
    final u2 = two?['firebase_uid']?.toString();
    if (u1 == myFirebaseUid) return two?['display_name']?.toString();
    if (u2 == myFirebaseUid) return one?['display_name']?.toString();
    return two?['display_name']?.toString() ?? one?['display_name']?.toString();
  }

  void setCouple(Map<String, dynamic>? c, {Map<String, dynamic>? p}) {
    couple = c;
    partners = p;
    notifyListeners();
  }

  Future<void> refreshFromApi(ApiService api) async {
    final res = await api.get('/api/couple/status') as Map<String, dynamic>;
    setCouple(
      res['couple'] as Map<String, dynamic>?,
      p: res['partners'] as Map<String, dynamic>?,
    );
  }

  String? get linkCode => couple?['link_code'] as String?;
  int? get coupleId => couple?['id'] as int?;
}
