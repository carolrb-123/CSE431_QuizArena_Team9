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
      _errorMessage = 'Failed to fetch question packs: ${e.toString()}';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Validation logic required by Task 5 spec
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
      final q = questions[i];
      if (q.text.trim().isEmpty) {
        return 'Question #${i + 1} text cannot be empty.';
      }
      if (q.options.length < 2 || q.options.any((opt) => opt.trim().isEmpty)) {
        return 'Question #${i + 1} must have at least 2 non-empty options.';
      }
      if (!q.options.contains(q.correctAnswer)) {
        return 'Question #${i + 1} correct answer must match one of its options.';
      }
    }
    return null; // Valid
  }

  Future<bool> createPack({
    required String creatorId,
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
      final newPack = Pack(
        id: '',
        creatorId: creatorId,
        title: title.trim(),
        description: description.trim(),
        questions: questions,
        syncStatus: 'pending',
      );
      await _packRepository.createPack(newPack);
      await fetchSharedPacks();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to create pack: ${e.toString()}';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}