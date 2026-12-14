import 'package:flutter_test/flutter_test.dart';
import 'package:project/view_models/pack_view_model.dart';
import 'package:project/data/repositories/fakes/fake_pack_repository.dart';
import 'package:project/models/question.dart';

void main() {
  group('PackViewModel Validation Tests', () {
    late PackViewModel viewModel;

    setUp(() {
      viewModel = PackViewModel(FakePackRepository());
    });

    test('validatePack returns error if title is empty', () {
      final error = viewModel.validatePack(
        title: '', // Empty
        description: 'Test Description',
        questions: [
          Question(
            id: '1',
            text: 'Q1',
            options: ['A', 'B', 'C', 'D'],
            correctAnswer: 'A',
          ),
          Question(
            id: '2',
            text: 'Q2',
            options: ['A', 'B', 'C', 'D'],
            correctAnswer: 'B',
          )
        ],
      );
      expect(error, isNotNull);
      expect(error, contains('title'));
    });

    test('validatePack returns error if there are less than 2 questions', () {
      final error = viewModel.validatePack(
        title: 'Valid Title',
        description: 'Test Description',
        questions: [
          Question(
            id: '1',
            text: 'Q1',
            options: ['A', 'B', 'C', 'D'],
            correctAnswer: 'A',
          ),
        ], // Only 1 question
      );
      expect(error, isNotNull);
      expect(error, contains('at least 2 questions'));
    });

    test('validatePack returns null (true) for valid pack data', () {
      final error = viewModel.validatePack(
        title: 'Math Quiz',
        description: 'Hard math questions',
        questions: [
          Question(
            id: 'q1',
            text: '1+1?',
            options: ['1', '2', '3', '4'],
            correctAnswer: '2',
          ),
          Question(
            id: 'q2',
            text: '2+2?',
            options: ['1', '2', '3', '4'],
            correctAnswer: '4',
          )
        ],
      );
      expect(error, isNull);
    });
  });
}