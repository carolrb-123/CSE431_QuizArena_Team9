import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:project/core/errors/app_exceptions.dart';
import 'package:project/models/game_models.dart';
import 'package:project/models/trivia_question.dart';

import '../helpers/fake_adapter.dart';

void main() {
  test('decodes base64 text including unicode and symbols', () {
    final q = TriviaQuestion.fromApiJson(
      apiQuestion('Café & <b>Tea</b>: "which"?', 'Café', ['A', 'B', 'C'], difficulty: 'hard'),
      categoryId: 9,
    );
    expect(q.question, 'Café & <b>Tea</b>: "which"?');
    expect(q.correctAnswer, 'Café');
    expect(q.difficulty, GameDifficulty.hard);
    expect(q.categoryId, 9);
  });

  test('stable id is deterministic', () {
    expect(TriviaQuestion.stableId('x'), TriviaQuestion.stableId('x'));
    expect(TriviaQuestion.stableId('x'), isNot(TriviaQuestion.stableId('y')));
  });

  test('toGameQuestion yields 4 options containing the correct answer once', () {
    final q = TriviaQuestion.fromApiJson(apiQuestion('Q?', 'Right', ['a', 'b', 'c']));
    final g = q.toGameQuestion(Random(1));
    expect(g.options.length, 4);
    expect(g.options.where((o) => o == 'Right').length, 1);
  });

  test('bad payload -> DataFormatException', () {
    expect(() => TriviaQuestion.fromApiJson({'question': 'not base64!!'}),
        throwsA(isA<DataFormatException>()));
  });
}
