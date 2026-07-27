import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../core/config/app_config.dart';
import '../services/api_service.dart';

enum AuthSessionKind { none, guest, couple }

class AuthProvider extends ChangeNotifier {
  User? user;
  bool loading = true;
  FirebaseAuth? _auth;

  AuthSessionKind session = AuthSessionKind.none;
  String? devFirebaseUid;
  String displayName = '';
  String? email;

  static const _kSession = 'auth_session_kind';
  static const _kUid = 'auth_dev_uid';
  static const _kName = 'auth_display_name';
  static const _kEmail = 'auth_email';

  late final ApiService api = ApiService(
    getIdToken: () async {
      if (!AppConfig.useFirebase) return null;
      final u = user;
      if (u == null) return null;
      return u.getIdToken();
    },
    getDevFirebaseUid: () => devFirebaseUid,
  );

  bool get isGuest => session == AuthSessionKind.guest;
  bool get isCoupleMember => session == AuthSessionKind.couple;
  bool get isSignedIn => session != AuthSessionKind.none;
  bool get canSyncCoupleData => isCoupleMember;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final kind = prefs.getString(_kSession);
    devFirebaseUid = prefs.getString(_kUid);
    displayName = prefs.getString(_kName) ?? '';
    email = prefs.getString(_kEmail);

    if (kind == 'guest') {
      session = AuthSessionKind.guest;
      devFirebaseUid ??= 'guest_${const Uuid().v4().substring(0, 8)}';
    } else if (kind == 'couple') {
      session = AuthSessionKind.couple;
    }

    if (AppConfig.useFirebase) {
      _auth = FirebaseAuth.instance;
      _auth!.authStateChanges().listen((u) {
        user = u;
        if (u != null) {
          session = AuthSessionKind.couple;
          displayName = u.displayName ?? displayName;
          email = u.email;
        }
        loading = false;
        notifyListeners();
      });
    } else {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSession, session.name);
    if (devFirebaseUid != null) await prefs.setString(_kUid, devFirebaseUid!);
    await prefs.setString(_kName, displayName);
    if (email != null) await prefs.setString(_kEmail, email!);
  }

  Future<void> continueAsGuest() async {
    session = AuthSessionKind.guest;
    devFirebaseUid = 'guest_${const Uuid().v4().substring(0, 8)}';
    displayName = 'Guest';
    email = null;
    await _persist();
    notifyListeners();
  }

  Future<void> signInDevCouple({
    required String email,
    required String password,
    required String name,
    bool register = false,
  }) async {
    final slug = email.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
    final short = slug.length > 20 ? slug.substring(0, 20) : slug;
    devFirebaseUid = 'couple_$short';
    displayName = name.isNotEmpty ? name : 'Partner';
    this.email = email;
    session = AuthSessionKind.couple;
    await _persist();
    try {
      await api.post('/api/auth/register', {
        'display_name': displayName,
        'email': email,
      });
    } catch (_) {}
    notifyListeners();
  }

  Future<void> signInEmail(String email, String password) async {
    if (!AppConfig.useFirebase) {
      await signInDevCouple(
        email: email,
        password: password,
        name: displayName.isNotEmpty ? displayName : email.split('@').first,
      );
      return;
    }
    await _auth!.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> registerEmail(String email, String password, String name) async {
    if (!AppConfig.useFirebase) {
      await signInDevCouple(email: email, password: password, name: name, register: true);
      return;
    }
    final cred = await _auth!.createUserWithEmailAndPassword(email: email, password: password);
    await cred.user?.updateDisplayName(name);
    await api.post('/api/auth/register', {
      'display_name': name,
      'email': email,
    });
  }

  Future<void> resetPassword(String email) async {
    if (!AppConfig.useFirebase) {
      throw Exception('Password reset requires Firebase. Contact support or use guest mode.');
    }
    await _auth!.sendPasswordResetEmail(email: email);
  }

  Future<void> signInGoogle() async {
    if (!AppConfig.useFirebase) {
      await signInDevCouple(
        email: 'google_user@couplesync.app',
        password: '',
        name: 'Google Partner',
      );
      return;
    }
    final google = GoogleSignIn();
    final account = await google.signIn();
    if (account == null) return;
    final authResult = await account.authentication;
    final credential = GoogleAuthProvider.credential(
      idToken: authResult.idToken,
      accessToken: authResult.accessToken,
    );
    await _auth!.signInWithCredential(credential);
    await api.post('/api/auth/register', {
      'display_name': account.displayName ?? 'Partner',
      'email': account.email,
    });
  }

  Future<void> signInPhone(String phone, PhoneAuthCredential credential) async {
    if (!AppConfig.useFirebase) {
      await signInDevCouple(
        email: '${phone.replaceAll(RegExp(r'[^0-9+]'), '')}@phone.couplesync.app',
        password: '',
        name: 'Phone User',
      );
      return;
    }
    await _auth!.signInWithCredential(credential);
  }

  Future<void> verifyPhone({
    required String phoneNumber,
    required void Function(PhoneAuthCredential) onVerified,
    required void Function(String verificationId) onCodeSent,
  }) async {
    if (!AppConfig.useFirebase) {
      onCodeSent('dev_phone_verification');
      return;
    }
    await _auth!.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: onVerified,
      verificationFailed: (e) => throw e,
      codeSent: (id, _) => onCodeSent(id),
      codeAutoRetrievalTimeout: (_) {},
    );
  }

  Future<void> updateProfile({required String name, String? emailAddress}) async {
    displayName = name.trim().isEmpty ? 'Partner' : name.trim();
    if (emailAddress != null && emailAddress.trim().isNotEmpty) {
      email = emailAddress.trim();
    }
    await _persist();
    if (session == AuthSessionKind.couple) {
      try {
        await api.post('/api/auth/register', {
          'display_name': displayName,
          'email': email,
        });
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> signOut() async {
    session = AuthSessionKind.none;
    devFirebaseUid = null;
    displayName = '';
    email = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSession);
    await prefs.remove(_kUid);
    await prefs.remove(_kName);
    await prefs.remove(_kEmail);
    if (AppConfig.useFirebase) {
      await GoogleSignIn().signOut();
      await _auth?.signOut();
    }
    notifyListeners();
  }
}
