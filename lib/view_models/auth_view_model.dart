import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../data/repositories/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(
    this._repository,
    this._getOrCreatePlayer, {
    this._setPresence,
  });

  final AuthRepository _repository;
  final Future<void> Function(String, String, bool)? _setPresence;
  final Future<String> Function({
    required String? firebaseUid,
    required String nickname,
  })
  _getOrCreatePlayer;

  String? _localPlayerId;
  String? get localPlayerId => _localPlayerId;

  String requireLocalPlayerId() =>
      _localPlayerId ?? (throw StateError('No active local player.'));

  User? get user => _repository.currentUser;
  bool get isGuest => _isGuest;
  String? get accountId => isGuest ? null : user?.uid;
  bool get isReady => _isReady;

  bool _isGuest = false;
  bool _isReady = false;
  bool isBusy = false;
  String? error;

  Future<void> initialize() async {
    await Future<void>.delayed(const Duration(milliseconds: 3000));
    if (user != null) await _run(_resolveLocalPlayer);
    _isReady = true;
    notifyListeners();
  }

  Future<void> _resolveLocalPlayer({bool guest = false}) async {
    _localPlayerId = null;
    _isGuest = false;
    final account = guest ? null : user;
    final name = account?.displayName?.trim();
    try {
      if (!guest && account == null) throw StateError('Missing account');
      _localPlayerId = await _getOrCreatePlayer(
        firebaseUid: account?.uid,
        nickname: guest
            ? 'Guest'
            : (name == null || name.isEmpty ? 'Player' : name),
      );
      _isGuest = guest;
      if (account != null) unawaited(_publishPresence(account, true));
    } catch (e) {
      debugPrint('Local player setup failed: $e');
      throw StateError(
        'Could not open your local profile. Try signing in again.',
      );
    }
  }

  Future<void> _publishPresence(User account, bool online) async {
    final publish = _setPresence;
    if (publish == null) return;
    final name = account.displayName?.trim();
    try {
      await publish(
        account.uid,
        name == null || name.isEmpty ? 'Player' : name,
        online,
      ).timeout(const Duration(seconds: 3));
    } catch (e) {
      // A missing connection must not prevent local play or lock users in.
      debugPrint('Could not confirm presence update: $e');
    }
  }

  Future<void> _signOutAccount() async {
    final account = user;
    if (account == null) return;
    // The write needs the current user's Firestore permissions.
    await _publishPresence(account, false);
    try {
      await _repository.signOut();
    } catch (_) {
      if (user?.uid == account.uid) unawaited(_publishPresence(account, true));
      rethrow;
    }
  }

  Future<bool> continueAsGuest() => _run(() async {
    await _signOutAccount();
    await _resolveLocalPlayer(guest: true);
  });

  Future<bool> signIn(String email, String password) {
    return _run(() async {
      await _repository.signIn(email, password);
      await _resolveLocalPlayer();
    });
  }

  Future<bool> createAccount(String name, String email, String password) {
    return _run(() async {
      try {
        await _repository.createAccount(name, email, password);
      } on FirebaseException catch (e) {
        // Authentication succeeded even if the Firestore profile write failed.
        if (e.plugin == 'cloud_firestore') await _resolveLocalPlayer();
        rethrow;
      }
      await _resolveLocalPlayer();
    });
  }

  Future<bool> sendPasswordReset(String email) {
    return _run(() => _repository.sendPasswordReset(email));
  }

  Future<bool> signOut() => _run(() async {
    if (!_isGuest) await _signOutAccount();
    _localPlayerId = null;
    _isGuest = false;
  });

  Future<bool> _run(Future<void> Function() action) async {
    if (isBusy) return false;
    isBusy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on StateError catch (exception) {
      error = exception.message;
      return false;
    } on FirebaseAuthException catch (exception) {
      error = exception.message ?? 'Please check your details and try again.';
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }
}
