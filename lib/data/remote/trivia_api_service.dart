import 'package:dio/dio.dart';

import '../../core/errors/app_exceptions.dart';
import '../../core/utils/json_utils.dart';
import '../../models/game_models.dart';
import '../../models/trivia_category.dart';
import '../../models/trivia_question.dart';

/// Thin wrapper over Dio. Throws only AppExceptions.
class TriviaApiService {
  TriviaApiService(this._dio);

  final Dio _dio;

  Future<List<TriviaCategory>> fetchCategories() => _guard(() async {
        final response = await _dio.get<dynamic>('/api_category.php');
        final list = asJsonMap(response.data)?['trivia_categories'];
        if (list is! List) throw const DataFormatException();
        return list
            .map((e) => TriviaCategory.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      });

  /// Multiple-choice questions, requested as base64 and decoded in the model.
  Future<List<TriviaQuestion>> fetchQuestions({
    required int amount,
    int? categoryId,
    GameDifficulty? difficulty,
  }) =>
      _guard(() async {
        final response = await _dio.get<dynamic>('/api.php', queryParameters: {
          'amount': amount.clamp(1, 50),
          'type': 'multiple',
          'encode': 'base64',
          if (categoryId != null) 'category': categoryId,
          if (difficulty != null) 'difficulty': difficulty.name,
        });
        final results = asJsonMap(response.data)?['results'];
        if (results is! List) throw const DataFormatException();
        return results
            .map((e) => TriviaQuestion.fromApiJson(
                  Map<String, dynamic>.from(e as Map),
                  categoryId: categoryId,
                ))
            .toList();
      });

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on DioException catch (e) {
      final error = e.error;
      throw error is AppException ? error : const UnknownApiException();
    } on AppException {
      rethrow;
    } on TypeError {
      throw const DataFormatException();
    } on FormatException {
      throw const DataFormatException();
    }
  }
}
