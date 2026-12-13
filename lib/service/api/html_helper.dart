import 'dart:convert';

import 'package:charset/charset.dart';
import 'package:dio/dio.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/model/course.dart';
import 'package:fzu_assistant/service/api/evaluation_required_exception.dart';
import 'package:fzu_assistant/service/api/session_expired_exception.dart';

/// 共享的 HTML 页面抓取方法，封装 GET/POST → decode → parse。
/// 内含评议检测逻辑，与 jwch 库 GetWithIdentifier / PostWithIdentifier 一致。
abstract final class HtmlHelper {
  static Dio get _dio => ApiClient.instance.dio;

  /// 课表与考场页面共用的学期选择框及 WebForms 提交令牌。
  static TermInfo parseTermInfo(Document doc) {
    final terms = doc
        .querySelectorAll('#ContentPlaceHolder1_DDL_xnxq option')
        .map((option) => option.attributes['value'] ?? '')
        .where((value) => value.isNotEmpty)
        .toList();
    if (terms.isEmpty) throw Exception('无可用学期');
    return TermInfo(
      terms: terms,
      viewState: doc.getElementById('__VIEWSTATE')?.attributes['value'] ?? '',
      eventValidation:
          doc.getElementById('__EVENTVALIDATION')?.attributes['value'] ?? '',
    );
  }

  static Future<Document> fetchHtml(
    String url, {
    Map<String, dynamic>? queryParameters,
  }) => _withSessionRetry(() async {
    final bytes = await _requestBytes(url, queryParameters: queryParameters);
    return _parse(bytes, url: url);
  });

  static Future<Document> postHtml(
    String url, {
    required Map<String, dynamic> data,
    Map<String, dynamic>? queryParameters,
  }) => _withSessionRetry(() async {
    final bytes = await _requestBytes(
      url,
      queryParameters: queryParameters,
      data: data,
    );
    return _parse(bytes, url: url);
  });

  /// GBK 编码页面专用（如校历）。
  static Future<(Document, String)> fetchHtmlGbk(
    String url, {
    Map<String, dynamic>? queryParameters,
  }) => _withSessionRetry(() async {
    final bytes = await _requestBytes(url, queryParameters: queryParameters);
    return _parseGbk(bytes, url: url);
  });

  static Future<(Document, String)> postHtmlGbk(
    String url, {
    required Map<String, dynamic> data,
    Map<String, dynamic>? queryParameters,
  }) => _withSessionRetry(() async {
    final bytes = await _requestBytes(
      url,
      queryParameters: queryParameters,
      data: data,
    );
    return _parseGbk(bytes, url: url);
  });

  /// 有些过期提示只能在解析 HTML 后识别，已经离开 Dio 拦截器，
  /// 因此在 HTML 请求边界再做一次有上限的重登重试。
  static Future<T> _withSessionRetry<T>(Future<T> Function() request) async {
    final session = ApiClient.instance.captureSession();
    try {
      final result = await request();
      session.check();
      return result;
    } on SessionExpiredException {
      // A stale response must not log a different/current session in again.
      session.check();
      final ok = await ApiClient.instance.refreshSession();
      if (!ok) rethrow;
      session.check();
      final result = await request();
      session.check();
      return result;
    } on DioException {
      session.check();
      rethrow;
    }
  }

  static Future<List<int>> _requestBytes(
    String url, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
  }) async {
    final options = Options(responseType: ResponseType.bytes);
    final Response<List<int>> response;
    try {
      response = data == null
          ? await _dio.get<List<int>>(
              url,
              queryParameters: queryParameters,
              options: options,
            )
          : await _dio.post<List<int>>(
              url,
              queryParameters: queryParameters,
              data: data,
              options: options,
            );
    } on DioException catch (error) {
      if (error.error is SessionExpiredException) throw error.error!;
      rethrow;
    }
    return _followIfNeeded(response);
  }

  static (Document, String) _parseGbk(List<int> bytes, {required String url}) {
    final html = gbk.decode(bytes, allowMalformed: true);
    _checkNologin(html);
    if (!_isEvaluationPage(url)) _checkEvaluation(html);
    return (html_parser.parse(html), html);
  }

  static List<int> _pageBytes(Response<List<int>> response) {
    if (response.statusCode != 200) {
      throw FormatException('教务页面请求失败（HTTP ${response.statusCode}）');
    }
    return response.data ?? [];
  }

  /// 处理 302 重定向：手动跟随并检测评议页面（与 jwch 逻辑一致）。
  static Future<List<int>> _followIfNeeded(Response<List<int>> response) async {
    final location = response.headers.value('Location');
    if (response.statusCode != 302 || location == null) {
      return _pageBytes(response);
    }
    final source = response.requestOptions.uri;
    final target = source.resolve(location);
    if (target.scheme != source.scheme ||
        target.authority != source.authority) {
      throw const FormatException('教务页面跳转到了其他站点');
    }
    final id = response.requestOptions.queryParameters['id'];
    // 评议跳回选课页时 Location 已带 id。再拼原请求的查询参数会发出两个 id，
    // 教务会把有效会话判为未登录。仅当目标沿用当前会话 id 时，才交给拦截器续期。
    final carriesSessionId = id != null && target.queryParameters['id'] == id;
    final redirected = await _dio.get<List<int>>(
      carriesSessionId ? '${target.origin}${target.path}' : target.toString(),
      queryParameters: carriesSessionId ? target.queryParametersAll : null,
      options: Options(responseType: ResponseType.bytes),
    );
    return _pageBytes(redirected);
  }

  static Document _parse(List<int> bytes, {String? url}) {
    final html = utf8.decode(bytes, allowMalformed: true);
    _checkNologin(html);
    if (url == null || !_isEvaluationPage(url)) {
      _checkEvaluation(html);
    }
    return html_parser.parse(html);
  }

  static bool _isEvaluationPage(String url) =>
      url.contains('/jscp/') ||
      url.contains('TeaEvaluation') ||
      url.contains('TeaList');

  static void _checkNologin(String html) {
    if (SessionExpiryDetector.isHtml(html)) {
      throw const SessionExpiredException();
    }
  }

  /// 检测是否被重定向到评议页面（与 jwch 库逻辑一致）。
  static void _checkEvaluation(String html) {
    if (EvaluationRequiredDetector.isRequired(html)) {
      throw const EvaluationRequiredException();
    }
  }
}
