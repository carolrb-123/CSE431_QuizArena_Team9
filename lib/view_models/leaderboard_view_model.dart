import 'package:flutter/foundation.dart';
import '../data/repositories/profile_repository.dart';
import '../models/player.dart';

enum LeaderboardType { global, weekly }

class LeaderboardViewModel extends ChangeNotifier {
  final ProfileRepository _profileRepository;

  LeaderboardViewModel(this._profileRepository);

  List<Player> _globalPlayers = [];
  List<Player> _weeklyPlayers = [];
  bool _isLoading = false;
  String? _errorMessage;
  LeaderboardType _selectedTab = LeaderboardType.global;

  List<Player> get globalPlayers => _globalPlayers;
  List<Player> get weeklyPlayers => _weeklyPlayers;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  LeaderboardType get selectedTab => _selectedTab;

  void setTab(LeaderboardType type) {
    _selectedTab = type;
    notifyListeners();
  }

  Future<void> fetchLeaderboards() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _globalPlayers = await _profileRepository.getGlobalLeaderboard();
      _weeklyPlayers = await _profileRepository.getWeeklyLeaderboard();
    } catch (_) {
      _errorMessage = 'Could not load the leaderboards. Please try again later.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
