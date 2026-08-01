import 'package:flutter/foundation.dart';

import '../models/app_user.dart';

/// Handles sign-in / registration state for the portal.
///
/// This is an in-memory stand-in so the app is fully usable without a
/// backend. Swap the method bodies for Firebase Auth calls once
/// `flutterfire configure` has been run for this project.
class AuthService extends ChangeNotifier {
  AuthService() {
    // Seed one demo account so the login page has something to try.
    _accounts['passenger@demo.com'] = _Account(
      password: 'password123',
      user: const AppUser(
        id: 'demo-user',
        fullName: 'Warren Gania',
        email: 'passenger@demo.com',
        phone: '+63 917 123 4567',
        passengerIdNumber: 'GSU-00123',
        homeAddress: 'Jordan, Guimaras',
      ),
    );
  }

  final Map<String, _Account> _accounts = {};

  AppUser? _currentUser;
  AppUser? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;

  bool _busy = false;
  bool get busy => _busy;

  Future<String?> login({required String email, required String password, bool remember = false}) async {
    _setBusy(true);
    await Future.delayed(const Duration(milliseconds: 600));
    final normalized = email.trim().toLowerCase();
    final account = _accounts[normalized];
    _setBusy(false);

    if (account == null) return 'No account found for that email.';
    if (account.password != password) return 'Incorrect password.';

    _currentUser = account.user;
    notifyListeners();
    return null;
  }

  /// Creates the account only — matches the reference flow where signing up
  /// does not sign the user in; they're sent back to the login form instead.
  Future<String?> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    _setBusy(true);
    await Future.delayed(const Duration(milliseconds: 700));
    final normalized = email.trim().toLowerCase();

    if (_accounts.containsKey(normalized)) {
      _setBusy(false);
      return 'An account with that email already exists.';
    }

    final user = AppUser(
      id: 'user-${DateTime.now().millisecondsSinceEpoch}',
      fullName: fullName.trim(),
      email: normalized,
      phone: phone.trim(),
    );
    _accounts[normalized] = _Account(password: password, user: user);
    _setBusy(false);
    notifyListeners();
    return null;
  }

  Future<String?> resetPassword(String email) async {
    _setBusy(true);
    await Future.delayed(const Duration(milliseconds: 500));
    final normalized = email.trim().toLowerCase();
    _setBusy(false);

    if (!_accounts.containsKey(normalized)) return 'No account found for that email.';
    return null;
  }

  void updateProfile(AppUser updated) {
    _currentUser = updated;
    final account = _accounts[updated.email];
    if (account != null) {
      _accounts[updated.email] = _Account(password: account.password, user: updated);
    }
    notifyListeners();
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }
}

class _Account {
  _Account({required this.password, required this.user});
  final String password;
  final AppUser user;
}
