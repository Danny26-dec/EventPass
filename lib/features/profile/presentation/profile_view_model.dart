import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../data/firestore_profile_repository.dart';
import '../domain/account_profile.dart';

class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel(this._repository, this.user);

  final FirestoreProfileRepository _repository;
  final User user;

  Future<AccountProfile> load() => _repository.fetch(user);

  Future<void> signOut() => FirebaseAuth.instance.signOut();
}
