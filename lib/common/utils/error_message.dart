import 'package:dio/dio.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/service/api/session_expired_exception.dart';

/// 保留教务处返回的具体原因，避免在界面展示异常类型、请求地址和响应正文。
String userErrorMessage(Object error, AppLocalizations? l10n) {
  if (error is SessionExpiredException ||
      (error is DioException && error.error is SessionExpiredException)) {
    return l10n?.ssoSessionExpired ?? 'Session expired';
  }
  if (error is DioException) {
    if (l10n == null) return 'Request failed';
    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => l10n.requestTimedOut,
      DioExceptionType.connectionError => l10n.connectionFailed,
      DioExceptionType.badCertificate => l10n.sslWarning,
      _ => l10n.requestFailed,
    };
  }
  if (error is StateError) return error.message;
  if (error is FormatException) return error.message;
  return error.toString().replaceFirst(RegExp(r'^Exception: '), '');
}
