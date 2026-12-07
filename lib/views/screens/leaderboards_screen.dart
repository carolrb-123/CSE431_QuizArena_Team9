import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../view_models/leaderboard_view_model.dart';
import '../../models/player.dart';

class LeaderboardsScreen extends StatefulWidget {
  const LeaderboardsScreen({super.key});

  @override
  State<LeaderboardsScreen> createState() => _LeaderboardsScreenState();
}

class _LeaderboardsScreenState extends State<LeaderboardsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LeaderboardViewModel>().fetchLeaderboards();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LeaderboardViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Leaderboards'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.public), text: 'Global'),
            Tab(icon: Icon(Icons.date_range), text: 'Weekly'),
          ],
        ),
      ),
      body: vm.isLoading
          ? const Center(child: CircularProgressIndicator())
          : vm.errorMessage != null
          ? Center(child: Text(vm.errorMessage!))
          : TabBarView(
        controller: _tabController,
        children: [
          _buildLeaderboardList(vm.globalPlayers, isWeekly: false),
          _buildLeaderboardList(vm.weeklyPlayers, isWeekly: true),
        ],
      ),
    );
  }

  Widget _buildLeaderboardList(List<Player> players, {required bool isWeekly}) {
    if (players.isEmpty) {
      return const Center(child: Text('No scores recorded yet!'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: players.length,
      itemBuilder: (context, index) {
        final player = players[index];
        final rank = index + 1;
        final score = isWeekly ? player.weeklyScore : player.totalScore;

        Widget rankBadge;
        if (rank == 1) {
          rankBadge = const CircleAvatar(
            backgroundColor: Colors.amber,
            child: Icon(Icons.emoji_events, color: Colors.white),
          );
        } else if (rank == 2) {
          rankBadge = const CircleAvatar(
            backgroundColor: Colors.grey,
            child: Icon(Icons.emoji_events, color: Colors.white),
          );
        } else if (rank == 3) {
          rankBadge = const CircleAvatar(
            backgroundColor: Colors.brown,
            child: Icon(Icons.emoji_events, color: Colors.white),
          );
        } else {
          rankBadge = CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Text('#$rank', style: const TextStyle(fontWeight: FontWeight.bold)),
          );
        }

        return Card(
          margin: const EdgeInsets.only(bottom: 8.0),
          child: ListTile(
            leading: rankBadge,
            title: Text(
              player.displayName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('Accuracy: ${(player.accuracy * 100).toStringAsFixed(1)}%'),
            trailing: Text(
              '$score pts',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        );
      },
    );
  }
}