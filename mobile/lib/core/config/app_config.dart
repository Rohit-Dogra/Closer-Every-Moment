/// Set to `true` when you run `dart run flutterfire configure` and want Auth / Firestore / Storage.
/// `false` = local dev without Firebase (use backend `DEV_AUTH_BYPASS=1` + `mobile/.env`).
class AppConfig {
  static const bool useFirebase = false;
}
