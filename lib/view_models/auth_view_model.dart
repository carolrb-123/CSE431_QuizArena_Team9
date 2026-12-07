import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../data/repositories/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repository);

  final AuthRepository _repository;

  User? get user => _repository.currentUser;
  bool get isGuest => _isGuest;
  bool get isReady => _isReady;

  bool _isGuest = false;
  bool _isReady = false;
  bool isBusy = false;
  String? error;

  Future<void> initialize() async {
    await Future<void>.delayed(const Duration(milliseconds: 3000));
    _isReady = true;
    notifyListeners();
  }

  void continueAsGuest() {
    _isGuest = true;
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) {
    return _run(() => _repository.signIn(email, password));
  }

  Future<bool> createAccount(String name, String email, String password) {
    return _run(() => _repository.createAccount(name, email, password));
  }

  Future<bool> sendPasswordReset(String email) {
    return _run(() => _repository.sendPasswordReset(email));
  }

  Future<bool> signOut() => _run(() async {
    if (!_isGuest) await _repository.signOut();
    _isGuest = false;
  });

  Future<bool> _run(Future<void> Function() action) async {
    isBusy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on FirebaseAuthException catch (exception) {
      error = exception.message ?? 'Please check your details and try again.';
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }
}
