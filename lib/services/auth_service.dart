import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';

/// Handles sign-in / registration state for the passenger portal, backed by
/// Firebase Auth + the shared `users` Firestore collection used by the
/// GSU.Go Admin dashboard.
class AuthService extends ChangeNotifier {
  AuthService() {
    fb.FirebaseAuth.instance.authStateChanges().listen(_onAuthStateChanged);
  }

  final _auth = fb.FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  AppUser? _currentUser;
  AppUser? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;

  bool _busy = false;
  bool get busy => _busy;

  // Suppresses the authStateChanges listener while register() is writing
  // the new user's Firestore doc — createUserWithEmailAndPassword signs
  // the user in immediately, which would otherwise race register()'s own
  // sign-out and briefly flash the dashboard before bouncing back to login.
  bool _registering = false;

  Future<void> _onAuthStateChanged(fb.User? user) async {
    if (_registering) return;
    if (user == null) {
      _currentUser = null;
      notifyListeners();
      return;
    }
    final snap = await _db.collection('users').doc(user.uid).get();
    if (!snap.exists || snap.data()?['role'] != 'Passenger') {
      _currentUser = null;
      notifyListeners();
      return;
    }
    _currentUser = AppUser.fromFirestore(user.uid, user.email ?? '', snap.data()!);
    notifyListeners();
  }

  Future<String?> login({required String email, required String password, bool remember = false}) async {
    _setBusy(true);
    try {
      final cred = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      final snap = await _db.collection('users').doc(cred.user!.uid).get();
      if (!snap.exists || snap.data()?['role'] != 'Passenger') {
        await _auth.signOut();
        return 'This account is not registered as a passenger.';
      }
      _currentUser = AppUser.fromFirestore(cred.user!.uid, cred.user!.email ?? '', snap.data()!);
      notifyListeners();
      return null;
    } on fb.FirebaseAuthException catch (e) {
      return _friendlyAuthError(e);
    } finally {
      _setBusy(false);
    }
  }

  /// Creates the account only — matches the reference flow where signing up
  /// does not sign the user in; they're sent back to the login form instead.
  Future<String?> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String department,
  }) async {
    _setBusy(true);
    _registering = true;
    try {
      final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
      final uid = cred.user!.uid;
      final today = DateTime.now().toIso8601String().substring(0, 10);

      await _db.collection('users').doc(uid).set({
        'name': fullName.trim(),
        'email': email.trim(),
        'role': 'Passenger',
        'department': department,
        'status': 'Active',
        'createdAt': today,
        'phone': phone.trim(),
        'passengerIdNumber': '',
        'homeAddress': '',
      });

      await _auth.signOut();
      return null;
    } on fb.FirebaseAuthException catch (e) {
      return _friendlyAuthError(e);
    } finally {
      _registering = false;
      _setBusy(false);
    }
  }

  Future<String?> resetPassword(String email) async {
    _setBusy(true);
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on fb.FirebaseAuthException catch (e) {
      return _friendlyAuthError(e);
    } finally {
      _setBusy(false);
    }
  }

  Future<void> updateProfile(AppUser updated) async {
    final uid = _currentUser?.id;
    if (uid == null) return;
    await _db.collection('users').doc(uid).update(updated.toProfileUpdate());
    _currentUser = updated;
    notifyListeners();
  }

  /// Saved separately from [updateProfile] — mirrors the admin web dashboard,
  /// which also writes `photoURL` as its own partial Firestore update rather
  /// than bundling it into the full profile-details save.
  Future<void> updateProfilePhoto(String dataUrl) async {
    final uid = _currentUser?.id;
    if (uid == null) return;
    await _db.collection('users').doc(uid).update({'photoURL': dataUrl});
    _currentUser = _currentUser?.copyWith(photoURL: dataUrl);
    notifyListeners();
  }

  Future<void> logout() async {
    await _auth.signOut();
  }

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }

  String _friendlyAuthError(fb.FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'invalid-credential':
        return 'No account found for that email.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'email-already-in-use':
        return 'An account with that email already exists.';
      case 'weak-password':
        return 'Password is too weak.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      default:
        return e.message ?? 'Something went wrong. Please try again.';
    }
  }
}
