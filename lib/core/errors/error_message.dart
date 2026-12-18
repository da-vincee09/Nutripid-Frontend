import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:meal_recommendation_app/core/errors/api_exception.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _genericMessage = 'Something went wrong. Please try again.';
const _networkMessage =
    'Could not reach the server. Check your internet connection and try again.';

/// Turns any error into short, plain text that is safe to show to users.
/// The technical details are printed to the debug console only.
String friendlyErrorMessage(Object error) {
  if (kDebugMode) debugPrint('Error caught: $error');

  // Errors your repositories already translated.
  if (error is ApiException) return error.message;

  // Login / register / reset-password errors from Supabase.
  if (error is AuthException) {
    final msg = error.message.toLowerCase();
    if (msg.contains('invalid login credentials')) {
      return 'Incorrect email or password.';
    }
    if (msg.contains('already registered') || msg.contains('already exists')) {
      return 'An account with this email already exists.';
    }
    if (msg.contains('email not confirmed')) {
      return 'Please confirm your email first, then log in.';
    }
    if (msg.contains('rate limit') || msg.contains('too many')) {
      return 'Too many attempts. Please wait a moment and try again.';
    }
    return error.message.isEmpty ? _genericMessage : error.message;
  }

  // Raw network errors that were not translated.
  if (error is DioException) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'That is taking too long. Please try again.';
      case DioExceptionType.connectionError:
        return _networkMessage;
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode ?? 0;
        if (status == 401) return 'Your session has expired. Please log in again.';
        if (status == 404) return 'We could not find what you were looking for.';
        if (status >= 400 && status < 500) {
          return 'That request could not be completed.';
        }
        return 'Something went wrong on our end. Please try again.';
      default:
        return _genericMessage;
    }
  }

  if (error is SocketException) return _networkMessage;
  if (error is TimeoutException) return 'That is taking too long. Please try again.';

  // FormatException, TypeError, etc. (parsing bugs) end up here.
  return _genericMessage;
}