
import 'package:flutter/foundation.dart';

import '../data/repositories/pack_repository.dart';
import '../models/pack.dart';
import '../models/question.dart';

class PackViewModel extends ChangeNotifier {
  final PackRepository _packRepository;

  PackViewModel(this._packRepository);

  List<Pack> _sharedPacks = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Pack> get sharedPacks => _sharedPacks;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchSharedPacks() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _sharedPacks = await _packRepository.getSharedPacks();
    } catch (e) {
      _errorMessage = 'Failed to fetch question packs: $e';
      debugPrint(_errorMessage);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Validates a question pack before creation.
  String? validatePack({
    required String title,
    required String description,
    required List<Question> questions,
  }) {
    if (title.trim().isEmpty) {
      return 'Pack title cannot be empty.';
    }

    if (questions.length < 2) {
      return 'Pack must contain at least 2 questions.';
    }

    for (int i = 0; i < questions.length; i++) {
      final question = questions[i];

      if (question.text.trim().isEmpty) {
        return 'Question #${i + 1} text cannot be empty.';
      }

      if (question.options.length < 2 ||
          question.options.any((option) => option.trim().isEmpty)) {
        return 'Question #${i + 1} must have at least 2 non-empty options.';
      }

      if (!question.options.contains(question.correctAnswer)) {
        return 'Question #${i + 1} correct answer must match one of its options.';
      }
    }

    return null;
  }

  Future<bool> createPack({
    required String creatorId,
    required String title,
    required String description,
    required List<Question> questions,
  }) async {
    // Validate creator ID.
    if (creatorId.trim().isEmpty) {
      _errorMessage = 'You must be signed in to create a question pack.';
      notifyListeners();
      return false;
    }

    // Validate pack contents.
    final validationError = validatePack(
      title: title,
      description: description,
      questions: questions,
    );

    if (validationError != null) {
      _errorMessage = validationError;
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final newPack = Pack(
        id: '',
        creatorId: creatorId,
        title: title.trim(),
        description: description.trim(),
        questions: questions,
        syncStatus: 'synced',
      );

      // FirestorePackRepository generates the actual document ID.
      final createdPackId =
          await _packRepository.createPack(newPack);

      debugPrint('Created pack ID: $createdPackId');

      // Refresh shared packs so the new pack appears immediately.
      _sharedPacks = await _packRepository.getSharedPacks();

      return true;
    } catch (e, stackTrace) {
      _errorMessage = 'Failed to create pack: $e';

      debugPrint(_errorMessage);
      debugPrintStack(stackTrace: stackTrace);

      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  Future<bool> updatePack({
    required Pack pack,
    required String title,
    required String description,
    required List<Question> questions,
  }) async {
    final validationError = validatePack(
      title: title,
      description: description,
      questions: questions,
    );

    if (validationError != null) {
      _errorMessage = validationError;
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updatedPack = Pack(
        id: pack.id,
        creatorId: pack.creatorId,
        title: title.trim(),
        description: description.trim(),
        questions: questions,
        syncStatus: pack.syncStatus,
        playCount: pack.playCount,
        cloudId: pack.cloudId,
      );

      await _packRepository.updatePack(updatedPack);
      _sharedPacks = await _packRepository.getSharedPacks();
      return true;
    } catch (e, stackTrace) {
      _errorMessage = 'Failed to update pack: $e';
      debugPrint(_errorMessage);
      debugPrintStack(stackTrace: stackTrace);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
