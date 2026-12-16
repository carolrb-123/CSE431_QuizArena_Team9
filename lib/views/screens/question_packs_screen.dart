import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../view_models/pack_view_model.dart';
import '../../view_models/auth_view_model.dart';
import '../../models/question.dart';
import '../../models/pack.dart';

class QuestionPacksScreen extends StatefulWidget {
  const QuestionPacksScreen({super.key});

  @override
  State<QuestionPacksScreen> createState() => _QuestionPacksScreenState();
}

class _QuestionPacksScreenState extends State<QuestionPacksScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PackViewModel>().fetchSharedPacks();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PackViewModel>();
    final authVm = context.watch<AuthViewModel>();
    final currentUserId = authVm.accountId;

    return Scaffold(
      appBar: AppBar(title: const Text('Question Packs')),
      body: vm.isLoading && vm.sharedPacks.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : vm.errorMessage != null && vm.sharedPacks.isEmpty
          ? Center(
              child: TextButton(
                onPressed: vm.fetchSharedPacks,
                child: const Text('Could not load shared packs. Tap to retry.'),
              ),
            )
          : vm.sharedPacks.isEmpty
          ? const Center(child: Text('No shared packs available yet.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: vm.sharedPacks.length,
              itemBuilder: (context, index) {
                final pack = vm.sharedPacks[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12.0),
                  child: ListTile(
                    onTap: () => _showPackDetails(context, pack, currentUserId),
                    leading: const CircleAvatar(child: Icon(Icons.style)),
                    title: Text(
                      pack.title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${pack.description}\n${pack.questions.length} Questions',
                    ),
                    isThreeLine: true,
                    trailing: IconButton(
                      icon: const Icon(Icons.share),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Shared link for "${pack.title}" copied!',
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: currentUserId == null
            ? () => context.push('/sign-in-required')
            : vm.isLoading
            ? null
            : () => showDialog(
                context: context,
                builder: (ctx) => const _PackEditorDialog(),
              ),
        icon: Icon(currentUserId == null ? Icons.lock_outline : Icons.add),
        label: Text(
          currentUserId == null ? 'Sign in to create a pack' : 'Create Pack',
        ),
      ),
    );
  }

  void _showPackDetails(
    BuildContext context,
    Pack pack,
    String? currentUserId,
  ) {
    final isOwner = pack.creatorId == currentUserId;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, controller) {
            return ListView(
              controller: controller,
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        pack.title,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    if (isOwner)
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () {
                          Navigator.pop(ctx);
                          showDialog(
                            context: context,
                            builder: (dialogCtx) => _PackEditorDialog(
                              packToEdit: pack,
                            ), // Edit Mode!
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  pack.description,
                  style: const TextStyle(color: Colors.grey, fontSize: 16),
                ),
                const Divider(height: 30),
                const Text(
                  'Questions in this pack:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const SizedBox(height: 10),
                ...pack.questions.map(
                  (q) => Card(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    child: ListTile(
                      title: Text(q.text),
                      subtitle: Text('Answer: ${q.correctAnswer}'),
                      leading: const Icon(Icons.help_outline),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    if (currentUserId == null) {
                      context.push('/sign-in-required');
                      return;
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Challenge mode using this pack coming soon!',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.bolt),
                  label: const Text('Challenge a Friend with this Pack'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// A dynamic dialog that handles BOTH Creating and Editing packs
class _PackEditorDialog extends StatefulWidget {
  final Pack? packToEdit; // If null, creates new. If provided, edits existing.

  const _PackEditorDialog({this.packToEdit});

  @override
  State<_PackEditorDialog> createState() => _PackEditorDialogState();
}

class _PackEditorDialogState extends State<_PackEditorDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late final List<Question> _questions;

  bool get isEditing => widget.packToEdit != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.packToEdit?.title ?? '',
    );
    _descController = TextEditingController(
      text: widget.packToEdit?.description ?? '',
    );

    // Copy questions to local list for editing, or start empty
    _questions = widget.packToEdit?.questions.toList() ?? [];
  }

  Future<void> _addNewQuestion() async {
    final Question? result = await showDialog(
      context: context,
      builder: (ctx) => const _QuestionEditorDialog(),
    );
    if (mounted && result != null) {
      setState(() => _questions.add(result));
    }
  }

  void _removeQuestion(int index) {
    setState(() {
      _questions.removeAt(index);
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(isEditing ? 'Edit Question Pack' : 'Create Question Pack'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Pack Title'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _descController,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Questions (${_questions.length})',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _addNewQuestion,
                    icon: const Icon(Icons.add),
                    label: const Text('Add'),
                  ),
                ],
              ),
              const Divider(),
              if (_questions.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16.0),
                  child: Text(
                    'No questions added yet. Tap "Add" to start.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ..._questions.asMap().entries.map((entry) {
                int index = entry.key;
                Question q = entry.value;

                return Card(
                  margin: const EdgeInsets.only(bottom: 8.0),
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: ListTile(
                    title: Text(q.text),
                    subtitle: Text('Answer: ${q.correctAnswer}'),
                    onTap: () async {
                      final Question? result = await showDialog(
                        context: context,
                        builder: (ctx) => _QuestionEditorDialog(question: q),
                      );
                      if (mounted && result != null) {
                        setState(() => _questions[index] = result);
                      }
                    },
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _removeQuestion(index),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            if (context.read<PackViewModel>().isLoading) return;
            final navigator = Navigator.of(context);
            final messenger = ScaffoldMessenger.of(context);
            final auth = context.read<AuthViewModel>();
            final creatorId = auth.accountId;
            if (creatorId == null) {
              navigator.pop();
              messenger.showSnackBar(
                const SnackBar(content: Text('Sign in to publish a pack.')),
              );
              return;
            }
            final vm = context.read<PackViewModel>();

            final success = isEditing
                ? await vm.updatePack(
                    pack: widget.packToEdit!,
                    title: _titleController.text,
                    description: _descController.text,
                    questions: _questions,
                  )
                : await vm.createPack(
                    creatorId: creatorId,
                    title: _titleController.text,
                    description: _descController.text,
                    questions: _questions,
                  );

            if (!mounted) return;

            if (success) {
              navigator.pop();
              messenger.showSnackBar(
                SnackBar(
                  content: Text(isEditing ? 'Pack updated!' : 'Pack created!'),
                ),
              );
            } else if (vm.errorMessage != null) {
              messenger.showSnackBar(
                SnackBar(
                  content: Text(vm.errorMessage!),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
          child: Text(isEditing ? 'Save Changes' : 'Create Pack'),
        ),
      ],
    );
  }
}

class _QuestionEditorDialog extends StatefulWidget {
  final Question? question;

  const _QuestionEditorDialog({this.question});

  @override
  State<_QuestionEditorDialog> createState() => _QuestionEditorDialogState();
}

class _QuestionEditorDialogState extends State<_QuestionEditorDialog> {
  late TextEditingController _textController;
  late List<TextEditingController> _optionControllers;
  int _correctIndex = 0;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.question?.text ?? '');

    final initialOptions = widget.question?.options.isNotEmpty == true
        ? widget.question!.options
        : List<String>.filled(4, '');

    _optionControllers = initialOptions
        .map((o) => TextEditingController(text: o))
        .toList();

    if (widget.question != null && widget.question!.correctAnswer.isNotEmpty) {
      _correctIndex = initialOptions.indexOf(widget.question!.correctAnswer);
      if (_correctIndex == -1) _correctIndex = 0;
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    for (final option in _optionControllers) {
      option.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.question == null ? 'Add Question' : 'Edit Question'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _textController,
              decoration: const InputDecoration(labelText: 'Question Text'),
              maxLines: 2,
            ),
            const SizedBox(height: 24),
            const Text(
              'Answers (Select the correct one):',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            RadioGroup<int>(
              groupValue: _correctIndex,
              onChanged: (value) => setState(() => _correctIndex = value ?? 0),
              child: Column(
                children: List.generate(_optionControllers.length, (index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Radio<int>(value: index),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _optionControllers[index],
                            decoration: InputDecoration(
                              labelText: 'Option ${index + 1}',
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final qText = _textController.text.trim();
            final opts = _optionControllers.map((c) => c.text.trim()).toList();
            if (qText.isEmpty ||
                opts.any((o) => o.isEmpty) ||
                opts.map((o) => o.toLowerCase()).toSet().length !=
                    opts.length) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Enter a question and distinct, nonempty answers.',
                  ),
                  backgroundColor: Colors.red,
                ),
              );
              return;
            }
            Navigator.pop(
              context,
              Question(
                id:
                    widget.question?.id ??
                    'q_new_${DateTime.now().millisecondsSinceEpoch}',
                text: qText,
                options: opts,
                correctAnswer: opts[_correctIndex],
                category: widget.question?.category ?? 'Custom',
                difficulty: widget.question?.difficulty ?? 'medium',
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
