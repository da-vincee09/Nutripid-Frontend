import 'package:dio/dio.dart';
import 'package:meal_recommendation_app/core/errors/api_exception.dart';
import 'package:meal_recommendation_app/core/networks/api_constants.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/data/models/recipe_suggestion_model.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/domain/entities/recipe_suggestion.dart';

abstract class RecipeSuggestionsRemoteDatasource {
  Future<String> uploadImage(String filePath);
  Future<RecipeSuggestionModel> submit(Map<String, dynamic> body);
  Future<List<RecipeSuggestionModel>> getMine();
}

class RecipeSuggestionsRemoteDatasourceImpl implements RecipeSuggestionsRemoteDatasource {
  final Dio _dio;

  // ignore: prefer_initializing_formals
  RecipeSuggestionsRemoteDatasourceImpl({required Dio dio}) : _dio = dio;

  // The backend only accepts known image types, so the type is set explicitly.
  String _mimeFor(String path) {
    final p = path.toLowerCase();
    if (p.endsWith('.png')) return 'image/png';
    if (p.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  @override
  Future<String> uploadImage(String filePath) async {
    try {
      final name = filePath.split(RegExp(r'[\\/]')).last;
      final form = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          filePath,
          filename: name,
          // If DioMediaType is unavailable in your Dio version, use
          // MediaType.parse(...) from package:http_parser/http_parser.dart.
          contentType: DioMediaType.parse(_mimeFor(filePath)),
        ),
      });
      final response = await _dio.post(
        ApiConstants.recipeSuggestionImage,
        data: form,
        options: Options(contentType: 'multipart/form-data'),
      );
      return (response.data as Map<String, dynamic>)['url'] as String;
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  @override
  Future<RecipeSuggestionModel> submit(Map<String, dynamic> body) async {
    try {
      final response = await _dio.post(ApiConstants.recipeSuggestions, data: body);
      return RecipeSuggestionModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  @override
  Future<List<RecipeSuggestionModel>> getMine() async {
    try {
      final response = await _dio.get(ApiConstants.recipeSuggestions);
      return (response.data as List<dynamic>)
          .map((e) => RecipeSuggestionModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Exception _mapDioException(DioException e) {
    final isConnectivityIssue = switch (e.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.connectionError =>
        true,
      _ => false,
    };

    if (isConnectivityIssue || e.response == null) return const NetworkException();

    switch (e.response?.statusCode) {
      case 401:
        return const UnauthorizedException();
      case 422:
        final errors = e.response?.data?['detail'] as List<dynamic>? ?? [];
        return ValidationException(errors);
      case 429:
        return const SuggestionLimitException();
      default:
        return const ServerException();
    }
  }
}