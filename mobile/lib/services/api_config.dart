import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// API base URL: in-app override (Settings) → `.env` → build-time define.
class ApiConfig {
  static String? _override;

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _override = prefs.getString('api_base_url_override')?.trim();
  }

  static String get baseUrl {
    if (_override != null && _override!.isNotEmpty) {
      return _override!.replaceAll(RegExp(r'/$'), '');
    }
    const fromDefine = String.fromEnvironment('API_BASE_URL');
    final fromEnv = dotenv.env['API_BASE_URL']?.trim();
    if (fromEnv != null && fromEnv.isNotEmpty) {
      return fromEnv.replaceAll(RegExp(r'/$'), '');
    }
    if (fromDefine.isNotEmpty) {
      return fromDefine.replaceAll(RegExp(r'/$'), '');
    }
    return 'http://10.0.2.2:4000';
  }

  static Future<void> setOverride(String? url) async {
    final trimmed = url?.trim();
    _override = (trimmed == null || trimmed.isEmpty) ? null : trimmed.replaceAll(RegExp(r'/$'), '');
    final prefs = await SharedPreferences.getInstance();
    if (_override == null) {
      await prefs.remove('api_base_url_override');
    } else {
      await prefs.setString('api_base_url_override', _override!);
    }
  }
}
