import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kAdmin = 'auth_admin';
const _kPassword = 'auth_password';
const _kLoggedIn = 'auth_logged_in';

const _defaultAdmin = 'admin';
const _defaultPassword = 'admin123';

class AuthProvider extends ChangeNotifier {
  String _admin = _defaultAdmin;
  bool _isLoggedIn = false;

  String get admin => _admin;
  bool get isLoggedIn => _isLoggedIn;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _admin = prefs.getString(_kAdmin) ?? _defaultAdmin;
    _isLoggedIn = prefs.getBool(_kLoggedIn) ?? false;
    notifyListeners();
  }

  Future<bool> login(String username, String password) async {
    final prefs = await SharedPreferences.getInstance();
    final storedAdmin = prefs.getString(_kAdmin) ?? _defaultAdmin;
    final storedPassword = prefs.getString(_kPassword) ?? _defaultPassword;

    if (username.trim() == storedAdmin && password == storedPassword) {
      _admin = storedAdmin;
      _isLoggedIn = true;
      await prefs.setBool(_kLoggedIn, true);
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> logout() async {
    _isLoggedIn = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kLoggedIn, false);
    notifyListeners();
  }

  /// Returns null on success, or an error message string on failure.
  Future<String?> changeCredentials({
    required String currentPassword,
    required String newAdmin,
    required String newPassword,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final storedPassword = prefs.getString(_kPassword) ?? _defaultPassword;

    if (currentPassword != storedPassword) {
      return 'Current password is incorrect.';
    }
    if (newAdmin.trim().isEmpty) {
      return 'Admin username cannot be empty.';
    }
    if (newPassword.length < 4) {
      return 'New password must be at least 4 characters.';
    }

    _admin = newAdmin.trim();
    await prefs.setString(_kAdmin, _admin);
    await prefs.setString(_kPassword, newPassword);
    notifyListeners();
    return null;
  }
}
