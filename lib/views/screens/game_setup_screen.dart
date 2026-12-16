
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/game_models.dart';
import '../../view_models/game_view_model.dart';
import '../../view_models/pack_view_model.dart';

class GameSetupScreen extends StatefulWidget {
  const GameSetupScreen({
    super.key,
    required this.mode,
    this.isDaily = false,
    this.initialCategoryId = 1,
    this.initialQuestionCount = 10,
  });

  final GameMode mode;
  final bool isDaily;
  final int initialCategoryId;
  final int initialQuestionCount;

  @override
  State<GameSetupScreen> createState() => _GameSetupScreenState();
}

class _GameSetupScreenState extends State<GameSetupScreen> {
  late int categoryId;
  late int questionCount;
  GameDifficulty difficulty = GameDifficulty.easy;

  bool _useQuestionPack = false;
  bool _isStartingGame = false;

  String? selectedPackId;

  final List<TextEditingController> _playerControllers =
      List.generate(4, (_) => TextEditingController());

  @override
  void initState() {
    super.initState();
    categoryId = widget.initialCategoryId;
    questionCount = widget.initialQuestionCount;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<PackViewModel>().fetchSharedPacks();
    });
  }

  bool get isPassAndPlay => widget.mode == GameMode.passAndPlay;

  @override
  void dispose() {
    for (final controller in _playerControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _startGame() async {
    if (_isStartingGame) return;

    final game = context.read<GameViewModel>();
    final packViewModel = context.read<PackViewModel>();

    final packs = packViewModel.sharedPacks;
    final matchingPacks =
        packs.where((pack) => pack.id == selectedPackId).toList();
    final selectedPack =
        matchingPacks.isEmpty ? null : matchingPacks.first;

    if (_useQuestionPack &&
        (selectedPack == null ||
            selectedPack.questions.length < questionCount)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a pack with enough questions.'),
        ),
      );
      return;
    }

    final playerNames = _playerControllers
        .map((controller) => controller.text.trim())
        .where((name) => name.isNotEmpty)
        .toList();

    if (isPassAndPlay && (playerNames.length < 2 || playerNames.length > 4)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter names for 2 to 4 players.'),
        ),
      );
      return;
    }

    setState(() => _isStartingGame = true);

    try {
      await game.startGame(
        selectedMode: widget.mode,
        selectedCategoryId: categoryId,
        selectedDifficulty: difficulty,
        selectedQuestionCount: questionCount,
        playerNames: playerNames,
        isDaily: widget.isDaily,
        selectedPackId: _useQuestionPack ? selectedPackId : null,
      );

      if (mounted) context.go('/game');
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start game: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isStartingGame = false);
    }
  }

  Widget _buildPackSelector(PackViewModel packViewModel) {
    final packs = packViewModel.sharedPacks;
    final matchingPacks =
        packs.where((pack) => pack.id == selectedPackId).toList();
    final selectedPack =
        matchingPacks.isEmpty ? null : matchingPacks.first;

    final hasEnoughQuestions =
        selectedPack != null &&
        selectedPack.questions.length >= questionCount;

    if (packViewModel.isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (packs.isEmpty) {
      return Text(
        packViewModel.errorMessage ?? 'No question packs available yet.',
        style: Theme.of(context).textTheme.bodyMedium,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: selectedPackId,
          isExpanded: true,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.library_books_outlined),
            hintText: 'Select a pack',
          ),
          items: packs.map((pack) {
            return DropdownMenuItem(
              value: pack.id,
              child: Text(
                '${pack.title} (${pack.questions.length} questions)',
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: _isStartingGame
              ? null
              : (value) => setState(() => selectedPackId = value),
        ),
        if (selectedPack != null) ...[
          const SizedBox(height: 8),
          Text(
            selectedPack.description,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            hasEnoughQuestions
                ? '${selectedPack.questions.length} questions available'
                : 'Not enough questions for a $questionCount-question game.',
            style: TextStyle(
              fontSize: 12,
              color: hasEnoughQuestions
                  ? Theme.of(context).colorScheme.onSurfaceVariant
                  : Theme.of(context).colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final game = context.read<GameViewModel>();
    final packViewModel = context.watch<PackViewModel>();
    final colors = Theme.of(context).colorScheme;

    final packs = packViewModel.sharedPacks;
    final matchingPacks =
        packs.where((pack) => pack.id == selectedPackId).toList();
    final selectedPack =
        matchingPacks.isEmpty ? null : matchingPacks.first;

    final canStartWithPack = selectedPack != null &&
        selectedPack.questions.length >= questionCount;

    return Scaffold(
      appBar: AppBar(
        title: Text(isPassAndPlay ? 'Pass & Play Setup' : 'Game Setup'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Choose your question source',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),

          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                label: Text('Category'),
                icon: Icon(Icons.category_outlined),
              ),
              ButtonSegment(
                value: true,
                label: Text('Question Pack'),
                icon: Icon(Icons.library_books_outlined),
              ),
            ],
            selected: {_useQuestionPack},
            onSelectionChanged: _isStartingGame
                ? null
                : (selection) =>
                    setState(() => _useQuestionPack = selection.first),
          ),

          const SizedBox(height: 16),

          Text(
            _useQuestionPack ? 'Choose a question pack' : 'Choose a category',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),

          if (_useQuestionPack)
            _buildPackSelector(packViewModel)
          else
            DropdownButtonFormField<int>(
              initialValue: categoryId,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: game.categories.map((category) {
                return DropdownMenuItem(
                  value: category.categoryId,
                  child: Text(category.name),
                );
              }).toList(),
              onChanged: _isStartingGame
                  ? null
                  : (value) {
                      if (value != null) setState(() => categoryId = value);
                    },
            ),

          const SizedBox(height: 22),

          Text(
            'Difficulty',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),

          Wrap(
            spacing: 8,
            children: GameDifficulty.values.map((item) {
              return ChoiceChip(
                label: Text(
                  '${item.name[0].toUpperCase()}${item.name.substring(1)}',
                ),
                selected: difficulty == item,
                onSelected: _isStartingGame
                    ? null
                    : (_) => setState(() => difficulty = item),
              );
            }).toList(),
          ),

          const SizedBox(height: 22),

          Text(
            'Number of questions',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),

          Wrap(
            spacing: 8,
            children: [3, 5, 10].map((count) {
              return ChoiceChip(
                label: Text('$count questions'),
                selected: questionCount == count,
                onSelected: _isStartingGame
                    ? null
                    : (_) => setState(() => questionCount = count),
              );
            }).toList(),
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
            Text(
              'Player names',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Enter between 2 and 4 names.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < 4; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextField(
                  controller: _playerControllers[i],
                  enabled: !_isStartingGame,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText:
                        'Player ${i + 1}${i < 2 ? ' (required)' : ' (optional)'}',
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                ),
              ),
          ],

          const SizedBox(height: 22),

          FilledButton(
            onPressed: _isStartingGame ||
                    (_useQuestionPack && !canStartWithPack)
                ? null
                : _startGame,
            child: _isStartingGame
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Start Game'),
          ),
        ],
      ),
    );
  }
}
