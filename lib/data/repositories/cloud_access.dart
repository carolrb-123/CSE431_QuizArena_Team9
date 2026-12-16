/// Checks the current Firebase session before account-specific operations.
class CloudAccess {
  CloudAccess(this.currentUid);

  final String? Function() currentUid;

  String requireAccount({String? ownerId}) {
    final uid = currentUid();
    if (uid == null || uid.isEmpty || (ownerId != null && ownerId != uid)) {
      throw StateError('Sign in with the account that owns this data.');
    }
    return uid;
  }
}
