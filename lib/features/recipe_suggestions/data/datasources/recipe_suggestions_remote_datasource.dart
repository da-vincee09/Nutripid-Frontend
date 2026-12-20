import 'package:dio/dio.dart';
import 'package:meal_recommendation_app/core/errors/api_exception.dart';
import 'package:meal_recommendation_app/core/networks/api_constants.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/data/models/recipe_suggestion_model.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/domain/entities/recipe_suggestion.dart';

// Talks to the recipe suggestion endpoints. Returns models on success and
// throws the app's own exceptions on failure, so callers never see Dio errors.
abstract class RecipeSuggestionsRemoteDatasource {
  // Uploads a photo and returns its URL. The URL is then included in the
  // body passed to submit().
  Future<String> uploadImage(String filePath);
  // Sends a new recipe suggestion from the current user.
  Future<RecipeSuggestionModel> submit(Map<String, dynamic> body);
  // Fetches the suggestions the current user has submitted.
  Future<List<RecipeSuggestionModel>> getMine();
}

class RecipeSuggestionsRemoteDatasourceImpl implements RecipeSuggestionsRemoteDatasource {
  final Dio _dio;

  // ignore: prefer_initializing_formals
  RecipeSuggestionsRemoteDatasourceImpl({required Dio dio}) : _dio = dio;

  // The backend only accepts known image types, so the type is set explicitly.
  // Anything that is not png or webp is sent as jpeg.
  String _mimeFor(String path) {
    final p = path.toLowerCase();
    if (p.endsWith('.png')) return 'image/png';
    if (p.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  @override
  Future<String> uploadImage(String filePath) async {
    try {
      // Splits on both / and \ so the file name works on any platform.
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
      // The backend replies with {"url": "..."}.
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

  // Converts a DioException into one of the app's exceptions, so the layers
  // above only deal with errors they know how to show.
  Exception _mapDioException(DioException e) {
    // Timeouts and connection failures all mean the same thing to the user:
    // the server could not be reached.
    final isConnectivityIssue = switch (e.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.connectionError =>
        true,
      _ => false,
    };

    // No response at all also counts as a network problem.
    if (isConnectivityIssue || e.response == null) return const NetworkException();

    switch (e.response?.statusCode) {
      case 401:
        // Missing or expired login.
        return const UnauthorizedException();
      case 422:
        // FastAPI returns the field errors as a list under "detail".
        final errors = e.response?.data?['detail'] as List<dynamic>? ?? [];
        return ValidationException(errors);
      case 429:
        // The user has hit the limit on how many suggestions they can submit.
        return const SuggestionLimitException();
      default:
        return const ServerException();
    }
  }
}