import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:fzu_assistant/model/evaluation.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/api/html_helper.dart';

mixin class EvaluationService {
  static const marksUrl =
      'https://jwcjwxt2.fzu.edu.cn:81/student/xyzk/cjyl/score_sheet.aspx';
  static const _evalBaseUrl = 'https://jwcjwxt2.fzu.edu.cn:81';
  static const _evalTeacherListUrl = '$_evalBaseUrl/student/jscp/TeaList.aspx';
  static const _evalTeacherUrl =
      '$_evalBaseUrl/student/jscp/TeaEvaluation.aspx';
  static const _evalCaptchaUrl = '$_evalBaseUrl/student/jscp/ValidNums.aspx';

  /// 获取待评议的教师列表。
  /// [type] 为 'xqxk'（学期选课）或 'score'（成绩查询）。
  Future<List<EvaluationTeacher>> getEvaluationTeachers(String type) async =>
      (await getPendingEvaluations(type)).teachers;

  Future<Document> _fetchEvaluationList(String type) {
    final id = ApiClient.instance.userId;
    if (id == null) throw Exception('未登录');
    return HtmlHelper.fetchHtml(
      _evalTeacherListUrl,
      queryParameters: {'id': id, 'bj': type},
    );
  }

  Future<PendingEvaluations> getPendingEvaluations(String type) async =>
      _parseEvaluationList(await _fetchEvaluationList(type), type);

  static PendingEvaluations _parseEvaluationList(Document doc, String type) {
    final base = Uri.parse(_evalTeacherListUrl);
    final teacherForm = Uri.parse(_evalTeacherUrl);
    final textbookForm = base.resolve('JCEvaluation.aspx');
    final teachers = <EvaluationTeacher>[];
    final textbooks = <TextbookEvaluation>[];
    // 成绩评议可能只剩教材。缺少 TeaEvaluation 链接不代表本页没有待评项目。
    for (final anchor in doc.querySelectorAll('a[href]')) {
      final link = Uri.tryParse(anchor.attributes['href']!);
      if (link == null) continue;
      final uri = base.resolveUri(link);
      if (uri.scheme != base.scheme || uri.authority != base.authority) {
        continue;
      }
      final params = uri.queryParameters;
      if (uri.path == teacherForm.path) {
        teachers.add(
          EvaluationTeacher(
            courseName: params['kcmc'] ?? '',
            teacherName: params['jsxm'] ?? '',
            params: {'bj': type, ...params},
          ),
        );
      } else if (uri.path == textbookForm.path) {
        final courseName = params['kcmc']?.trim() ?? '';
        textbooks.add((
          courseName: courseName,
          form: textbookForm.replace(
            queryParameters: {'bj': type, ...uri.queryParametersAll}
              ..remove('id'),
          ),
        ));
      }
    }

    return (teachers: teachers, textbooks: textbooks);
  }

  /// 获取评议验证码图片。
  Future<Uint8List> getEvaluationCaptcha() async {
    final resp = await ApiClient.instance.dio.get<List<int>>(
      _evalCaptchaUrl,
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(resp.data!);
  }

  /// 提交单个教师的评议。
  /// 返回 true 表示成功，false 表示验证码错误。
  Future<bool> submitEvaluation(
    Map<String, String> teacherParams,
    String score,
    String comment,
    String captcha,
  ) => _submitEvaluationForm(_evalTeacherUrl, teacherParams, {
    r'ctl00$ContentPlaceHolder1$TB_zf': score,
    r'ctl00$ContentPlaceHolder1$TB_pj': comment,
  }, captcha);

  Future<bool> submitTextbookEvaluation(
    TextbookEvaluation textbook,
    TextbookFeedback feedback,
    String captcha,
  ) {
    if (!feedback.complete) throw ArgumentError('请完成五项教材评议');
    return _submitEvaluationForm(
      '$_evalBaseUrl/student/jscp/JCEvaluation.aspx',
      textbook.form.queryParameters,
      {
        // 教务按固定题号和中文选项值收表。调整界面顺序或翻译时须保留这两者。
        for (final dimension in TextbookDimension.values)
          'ctl00\$ContentPlaceHolder1\$RadioButtonList${dimension.fieldNumber}':
              feedback.ratings[dimension]!.formValue,
        r'ctl00$ContentPlaceHolder1$TB_pj': feedback.suggestion.trim(),
      },
      captcha,
    );
  }

  Future<bool> _submitEvaluationForm(
    String url,
    Map<String, String> courseParams,
    Map<String, String> fields,
    String captcha,
  ) async {
    // Step 1: GET 获取 ASP.NET 表单令牌
    final session = ApiClient.instance.captureSession();
    if (session.identifier == null) throw Exception('未登录');
    final params = {...courseParams, 'id': session.identifier};
    final getDoc = await HtmlHelper.fetchHtml(url, queryParameters: params);
    session.check();

    final viewState =
        getDoc.getElementById('__VIEWSTATE')?.attributes['value'] ?? '';
    final viewStateGenerator =
        getDoc.getElementById('__VIEWSTATEGENERATOR')?.attributes['value'] ??
        '';
    final eventValidation =
        getDoc.getElementById('__EVENTVALIDATION')?.attributes['value'] ?? '';
    if (viewState.isEmpty || eventValidation.isEmpty) {
      final message = HtmlHelper.extractFormAlert(getDoc);
      throw Exception(message ?? '未获取到评议表单，请刷新待评议课程后重试');
    }

    // Step 2: POST 提交评议
    final resp = await ApiClient.instance.postOnce<List<int>>(
      url,
      session: session,
      queryParameters: courseParams,
      data: {
        '__VIEWSTATE': viewState,
        '__VIEWSTATEGENERATOR': viewStateGenerator,
        '__EVENTVALIDATION': eventValidation,
        ...fields,
        'ctl00\$ContentPlaceHolder1\$verifycode': captcha,
        'ctl00\$ContentPlaceHolder1\$Button_xk': '确定',
      },
    );

    session.check();
    final body = HtmlHelper.formResponseBody(resp);
    if (resp.statusCode != 200 && resp.statusCode != 302) {
      throw Exception('评议提交失败（HTTP ${resp.statusCode}）');
    }
    final doc = html_parser.parse(body);
    final message = HtmlHelper.extractFormAlert(doc);
    if (message?.contains('验证码校验错误') == true) return false;
    doc.querySelectorAll('script, style').forEach((node) => node.remove());
    final text = message ?? doc.body?.text.trim() ?? '';
    if (resp.statusCode == 200 &&
        RegExp(r'^(?:评议|评价|提交)成功[！!。]?$').hasMatch(text)) {
      return true;
    }
    if (message != null) throw Exception(message);

    // 部分 WebForms 只返回空白页或跳转。只读回查原入口，绝不重发评议。
    const unconfirmed = FormatException('教务系统未确认评议结果，请刷新待评议课程后查看');
    final type = courseParams['bj'];
    if (type == null ||
        (type != 'score' && type != 'xqxk') ||
        RegExp('失败|出错|繁忙|异常').hasMatch(text)) {
      throw unconfirmed;
    }
    if (resp.statusCode == 302) {
      final location = resp.headers.value('Location');
      final target = location == null ? null : Uri.parse(url).resolve(location);
      if (target == null ||
          target.origin != _evalBaseUrl ||
          !{
            Uri.parse(_evalTeacherListUrl).path,
            if (type == 'score') Uri.parse(marksUrl).path,
            if (type == 'xqxk') '/student/glxk/xqxk/xqxk_cszt.aspx',
          }.contains(target.path)) {
        throw unconfirmed;
      }
    }
    final list = await _fetchEvaluationList(type);
    session.check();
    list.querySelectorAll('script, style').forEach((node) => node.remove());
    final pending = _parseEvaluationList(list, type);
    if (pending.teachers.isEmpty && pending.textbooks.isEmpty) {
      // 完成最后一项后，教务会跳回成绩或选课页。空响应不能证明已完成。
      if (list.querySelector('#ContentPlaceHolder1_DataList_xxk tr') == null &&
          !RegExp('暂无待评议|没有待评议|已完成全部评议').hasMatch(list.body?.text ?? '')) {
        throw unconfirmed;
      }
      return true;
    }
    final teacher = url == _evalTeacherUrl;
    final remaining = teacher
        ? pending.teachers.map((item) => item.params)
        : pending.textbooks.map((item) => item.form.queryParameters);
    for (final item in remaining) {
      // 仅凭缺失字段不能排除同一门课。忽略每次续期都会变化的 id。
      final keys = ['kkxq', 'kcdm', 'kcmc', if (teacher) 'jsxm'];
      final different = keys.any((key) {
        final before = courseParams[key]?.trim() ?? '';
        final after = item[key]?.trim() ?? '';
        return before.isNotEmpty && after.isNotEmpty && before != after;
      });
      if (!different) throw unconfirmed;
    }
    return true;
  }
}
