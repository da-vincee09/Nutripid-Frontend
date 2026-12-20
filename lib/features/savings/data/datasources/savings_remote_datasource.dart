import 'package:dio/dio.dart';
import 'package:meal_recommendation_app/core/errors/api_exception.dart';
import 'package:meal_recommendation_app/core/networks/api_constants.dart';
import 'package:meal_recommendation_app/features/savings/data/models/savings_summary_model.dart';

// Talks to the savings endpoint. Returns a model on success and throws the
// app's own exceptions on failure, so callers never see Dio errors.
abstract class SavingsRemoteDatasource {
  // Fetches the savings summary for the chosen period (for example weekly
  // or monthly).
  Future<SavingsSummaryModel> getSummary(SavingsPeriod period);
}

class SavingsRemoteDatasourceImpl implements SavingsRemoteDatasource {
  final Dio _dio;

  // ignore: prefer_initializing_formals
  SavingsRemoteDatasourceImpl({required Dio dio}) : _dio = dio;

  @override
  Future<SavingsSummaryModel> getSummary(SavingsPeriod period) async {
    try {
      // The period is sent as a query parameter, using the value the API
      // expects rather than the enum name.
      final response = await _dio.get(
        ApiConstants.savingsSummary,
        queryParameters: {'period': period.apiValue},
      );
      return SavingsSummaryModel.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  // Converts Dio errors into the application's custom API exceptions.
  ApiException _mapDioException(DioException e) {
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
    if (isConnectivityIssue || e.response == null) {
      return const NetworkException();
    }

    // FastAPI puts the error under "detail". The body is checked to be a map
    // first, since a proxy error page could be plain text or HTML.
    final detail = e.response?.data is Map
        ? (e.response?.data as Map)['detail']
        : null;

    switch (e.response?.statusCode) {
      case 400:
        // The server's own message is used when it is a string, otherwise a
        // generic one.
        return BadRequestException(
          detail is String ? detail : 'That request could not be completed.',
        );
      case 401:
        // Missing or expired login.
        return const UnauthorizedException();
      case 422:
        // For validation errors, "detail" is a list of field errors.
        final errors = detail is List<dynamic> ? detail : <dynamic>[];
        return ValidationException(errors);
      default:
        return const ServerException();
    }
  }
}