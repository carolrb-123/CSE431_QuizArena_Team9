import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/game_models.dart';
import '../../view_models/game_view_model.dart';

class GameSetupScreen extends StatefulWidget {
  const GameSetupScreen({super.key, required this.mode});
  final GameMode mode;

  @override
  State<GameSetupScreen> createState() => _GameSetupScreenState();
}

class _GameSetupScreenState extends State<GameSetupScreen> {
  int categoryId = 1;
  GameDifficulty difficulty = GameDifficulty.easy;
  int questionCount = 10;
  final List<TextEditingController> _playerControllers =
      List.generate(4, (_) => TextEditingController());

  @override
  void dispose() {
    for (final controller in _playerControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final game = context.read<GameViewModel>();
    final isPassAndPlay = widget.mode == GameMode.passAndPlay;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(isPassAndPlay ? 'Pass & Play Setup' : 'Game Setup'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Choose a category', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          DropdownButtonFormField<int>(
            initialValue: categoryId,
            decoration: const InputDecoration(prefixIcon: Icon(Icons.category_outlined)),
            items: game.categories.map((category) => DropdownMenuItem<int>(
              value: category.categoryId,
              child: Text(category.name),
            )).toList(),
            onChanged: (value) {
              if (value != null) setState(() => categoryId = value);
            },
          ),
          const SizedBox(height: 22),
          Text('Difficulty', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: GameDifficulty.values.map((item) {
              final selected = difficulty == item;
              return ChoiceChip(
                label: Text(item.name[0].toUpperCase() + item.name.substring(1)),
                selected: selected,
                onSelected: (_) => setState(() => difficulty = item),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
          Text('Number of questions', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [3, 5, 10].map((count) => ChoiceChip(
              label: Text('$count questions'),
              selected: questionCount == count,
              onSelected: (_) => setState(() => questionCount = count),
            )).toList(),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: Icon(Icons.timer_outlined, color: colors.primary),
              title: const Text('Time per question'),
              trailing: const Text('10 seconds'),
            ),
          ),
          if (isPassAndPlay) ...[
            const SizedBox(height: 18),
            Text('Player names', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('Enter between 2 and 4 names.',
              style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 10),
            for (var i = 0; i < 4; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextField(
                  controller: _playerControllers[i],
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Player ${i + 1}${i < 2 ? ' (required)' : ' (optional)'}',
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                ),
              ),
          ],
          const SizedBox(height: 22),
          FilledButton(
            onPressed: () {
              final playerNames = _playerControllers
                  .map((controller) => controller.text.trim())
                  .where((name) => name.isNotEmpty)
                  .toList();

              if (isPassAndPlay && (playerNames.length < 2 || playerNames.length > 4)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Enter names for 2 to 4 players.')),
                );
                return;
              }

              game.startGame(
                selectedMode: widget.mode,
                selectedCategoryId: categoryId,
                selectedDifficulty: difficulty,
                selectedQuestionCount: questionCount,
                playerNames: playerNames,
              );
              context.go('/game');
            },
            child: const Text('Start Game'),
          ),
        ],
      ),
    );
  }
}
