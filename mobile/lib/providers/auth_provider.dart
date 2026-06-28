import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../core/config/app_config.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  User? user;
  bool loading = true;
  FirebaseAuth? _auth;

  late final ApiService api = ApiService(
    getIdToken: () async {
      if (!AppConfig.useFirebase) return null;
      final u = user;
      if (u == null) return null;
      return u.getIdToken();
    },
  );

  Future<void> init() async {
    if (!AppConfig.useFirebase) {
      loading = false;
      notifyListeners();
      return;
    }
    _auth = FirebaseAuth.instance;
    _auth!.authStateChanges().listen((u) {
      user = u;
      loading = false;
      notifyListeners();
    });
  }

  /// Firebase off: treat as signed-in for local dev (API uses DEV_AUTH_BYPASS header).
  bool get isSignedIn => AppConfig.useFirebase ? user != null : true;

  Future<void> signInEmail(String email, String password) async {
    if (!AppConfig.useFirebase) return;
    await _auth!.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> registerEmail(String email, String password, String name) async {
    if (!AppConfig.useFirebase) return;
    final cred = await _auth!.createUserWithEmailAndPassword(email: email, password: password);
    await cred.user?.updateDisplayName(name);
    await api.post('/api/auth/register', {
      'display_name': name,
      'email': email,
    });
  }

  Future<void> signInGoogle() async {
    if (!AppConfig.useFirebase) return;
    final google = GoogleSignIn();
    final account = await google.signIn();
    if (account == null) return;
    final auth = await account.authentication;
    final credential = GoogleAuthProvider.credential(
      idToken: auth.idToken,
      accessToken: auth.accessToken,
    );
    await _auth!.signInWithCredential(credential);
    await api.post('/api/auth/register', {
      'display_name': account.displayName ?? 'Partner',
      'email': account.email,
    });
  }

  Future<void> signInPhone(String phone, PhoneAuthCredential credential) async {
    if (!AppConfig.useFirebase) return;
    await _auth!.signInWithCredential(credential);
  }

  Future<void> verifyPhone({
    required String phoneNumber,
    required void Function(PhoneAuthCredential) onVerified,
    required void Function(String verificationId) onCodeSent,
  }) async {
    if (!AppConfig.useFirebase) return;
    await _auth!.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (cred) => onVerified(cred),
      verificationFailed: (e) => throw e,
      codeSent: (id, _) => onCodeSent(id),
      codeAutoRetrievalTimeout: (_) {},
    );
  }

  Future<void> signOut() async {
    if (!AppConfig.useFirebase) return;
    await GoogleSignIn().signOut();
    await _auth!.signOut();
  }
}
