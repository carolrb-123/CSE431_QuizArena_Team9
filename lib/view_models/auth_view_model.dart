import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../data/repositories/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repository);

  final AuthRepository _repository;

  User? get user => _repository.currentUser;
  bool isBusy = false;
  String? error;

  Future<bool> signIn(String email, String password) {
    return _run(() => _repository.signIn(email, password));
  }

  Future<bool> createAccount(String name, String email, String password) {
    return _run(() => _repository.createAccount(name, email, password));
  }

  Future<bool> sendPasswordReset(String email) {
    return _run(() => _repository.sendPasswordReset(email));
  }

  Future<bool> signOut() => _run(_repository.signOut);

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
