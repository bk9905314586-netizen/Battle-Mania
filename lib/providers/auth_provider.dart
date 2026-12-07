import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api.dart';
import '../core/nav.dart';
import '../screens/auth/login_screen.dart';

class AuthProvider extends ChangeNotifier {
  final FlutterSecureStorage _secure = const FlutterSecureStorage();
  Map<String, dynamic>? user;

  bool get loggedIn => Api.token != null && user != null;
  double get balance => toD(user?['wallet_balance']);
  double get depositCoins => toD(user?['deposit_balance']);
  double get winningCoins => toD(user?['winning_balance']);
  String get username => (user?['username'] ?? '').toString();

  AuthProvider() {
    Api.onUnauthorized = _forceLogout;
  }

  /// Called at app start. true = saved session is valid.
  Future<bool> restore() async {
    String? t;
    try {
      t = await _secure.read(key: 'token');
    } catch (_) {
      t = null;
    }
    if (t == null || t.isEmpty) return false;
    Api.token = t;
    try {
      await refreshUser();
      return true;
    } on ApiException catch (e) {
      if (e.status == 401 || e.status == 403 || e.code == 'unauthorized' || e.code == 'account_blocked') {
        await _clear();
        return false;
      }
      rethrow; // network / server problem: let the splash screen show Retry
    }
  }

  Future<void> refreshUser() async {
    final d = await Api.get('profile/get.php');
    user = asMap(d['user']);
    notifyListeners();
  }

  Future<void> login(String identifier, String password, bool remember) async {
    final d = await Api.post('auth/login.php', {'identifier': identifier, 'password': password, 'device': 'android'});
    await _startSession(d, remember);
    final p = await SharedPreferences.getInstance();
    if (remember) {
      await p.setString('last_identifier', identifier);
    } else {
      await p.remove('last_identifier');
    }
  }

  Future<void> register(Map<String, dynamic> body) async {
    body['device'] = 'android';
    final d = await Api.post('auth/register.php', body);
    await _startSession(d, true);
  }

  Future<void> _startSession(Map<String, dynamic> d, bool remember) async {
    Api.token = d['token'].toString();
    user = asMap(d['user']);
    try {
      if (remember) {
        await _secure.write(key: 'token', value: Api.token);
      } else {
        await _secure.delete(key: 'token');
      }
    } catch (_) {}
    notifyListeners();
  }

  void setBalance(double b) {
    if (user != null) {
      user!['wallet_balance'] = b;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    try {
      await Api.post('auth/logout.php');
    } catch (_) {}
    await _clear();
    notifyListeners();
  }

  Future<void> _clear() async {
    Api.token = null;
    user = null;
    try {
      await _secure.delete(key: 'token');
    } catch (_) {}
  }

  void _forceLogout() {
    if (Api.token == null) return;
    _clear();
    notifyListeners();
    navKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (r) => false,
    );
  }
}
