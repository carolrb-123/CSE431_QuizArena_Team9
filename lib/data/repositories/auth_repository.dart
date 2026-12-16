import 'package:firebase_auth/firebase_auth.dart';
import '../../models/player.dart';

class AuthRepository {
  AuthRepository(this._firebaseAuth, this._createProfileIfMissing);

  final FirebaseAuth _firebaseAuth;
  final Future<void> Function(Player) _createProfileIfMissing;

  User? get currentUser => _firebaseAuth.currentUser;

  Future<void> signIn(String email, String password) async {
    await _firebaseAuth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<void> createAccount(String name, String email, String password) async {
    final credential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user!;
    await user.updateDisplayName(name);
    await _createProfileIfMissing(
      Player(
        id: user.uid,
        firebaseUid: user.uid,
        displayName: name,
        createdAt: user.metadata.creationTime ?? DateTime.now().toUtc(),
      ),
    );
  }

  Future<void> sendPasswordReset(String email) {
    return _firebaseAuth.sendPasswordResetEmail(email: email);
  }

  Future<void> signOut() => _firebaseAuth.signOut();
}
