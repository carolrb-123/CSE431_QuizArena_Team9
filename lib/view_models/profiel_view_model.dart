import 'package:flutter/foundation.dart';
import '../data/repositories/profile_repository.dart';
import '../models/player.dart';

class ProfileViewModel extends ChangeNotifier {
  final ProfileRepository _profileRepository;

  ProfileViewModel(this._profileRepository);

  Player? _player;
  bool _isLoading = false;
  String? _errorMessage;

  Player? get player => _player;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadProfile(String userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _player = await _profileRepository.getProfile(userId);
    } catch (e) {
      _errorMessage = 'Failed to load profile: ${e.toString()}';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}