// ============ EDIT THIS ============
// Your backend folder URL, with trailing slash. Use https.
const String kBackendBase = 'http://battlemania.infinityfreeapp.com/backend/';
// ===================================

const String kApiBase = '${kBackendBase}api/';
const String kAppName = 'BATTLE MANIA';

/// Values loaded from the server (api/app/config.php) at app start.
class AppConfig {
  static String appName = kAppName;
  static String? logoUrl;
  static String? splashUrl;
  static String supportEmail = '';
  static String supportPhone = '';
  static bool maintenance = false;

  static void apply(Map<String, dynamic> d) {
    appName = (d['app_name'] ?? kAppName).toString();
    logoUrl = _s(d['logo_url']);
    splashUrl = _s(d['splash_url']);
    supportEmail = (d['support_email'] ?? '').toString();
    supportPhone = (d['support_phone'] ?? '').toString();
    maintenance = d['maintenance'] == true;
  }

  static String? _s(dynamic v) {
    final s = v?.toString() ?? '';
    return s.isEmpty ? null : s;
  }
}
