import 'package:dio/dio.dart';

class ApiException implements Exception {
  final int? statusCode;
  final String message;
  final Map<String, dynamic>? details;

  const ApiException({
    this.statusCode,
    required this.message,
    this.details,
  });

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isConflict => statusCode == 409;
  bool get isLocked => statusCode == 423;
  bool get isRateLimited => statusCode == 429;

  factory ApiException.fromDioException(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return const ApiException(message: 'انتهت مهلة الاتصال بالخادم، تحقق من الإنترنت.');
    }

    if (e.type == DioExceptionType.connectionError) {
      return const ApiException(message: 'تعذر الاتصال بالخادم، تأكد من توفر الإنترنت.');
    }

    final status = e.response?.statusCode;
    final data = e.response?.data;

    if (status == 429) {
      return const ApiException(
        statusCode: 429,
        message: 'عدد الطلبات كبير جداً، يرجى الانتظار قليلاً والمحاولة مجدداً.',
      );
    }

    if (data is String && data.trim().isNotEmpty) {
      return ApiException(statusCode: status, message: data.replaceAll('"', '').trim());
    }

    if (data is Map<String, dynamic>) {
      final msg = data['error'] ??
          data['detail'] ??
          data['title'] ??
          data['message'];
      if (msg is String && msg.trim().isNotEmpty) {
        return ApiException(statusCode: status, message: msg, details: data);
      }
      return ApiException(
        statusCode: status,
        message: _defaultMessageForStatus(status),
        details: data,
      );
    }

    return ApiException(
      statusCode: status,
      message: _defaultMessageForStatus(status),
    );
  }

  static String _defaultMessageForStatus(int? status) {
    return switch (status) {
      400 => 'بيانات الطلب غير صالحة.',
      401 => 'انتهت الجلسة أو بيانات الدخول غير صحيحة.',
      403 => 'ليس لديك صلاحية لتنفيذ هذه العملية.',
      404 => 'العنصر المطلوب غير موجود.',
      409 => 'تعارض في البيانات أو تم تنفيذ العملية مسبقاً.',
      423 => 'تم قفل الحساب مؤقتاً بسبب محاولات دخول خاطئة.',
      500 => 'حدث خطأ داخلي في الخادم.',
      _ => 'حدث خطأ غير متوقع.',
    };
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}