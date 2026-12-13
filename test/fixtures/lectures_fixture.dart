import 'dart:typed_data';

import 'package:charset/charset.dart';
import 'package:dio/dio.dart';

/// Local-only fixture for exercising the real ApiClient/HtmlHelper request path.
class LecturesFixtureAdapter implements HttpClientAdapter {
  static const creditsHtml = '''
    <table id="ContentPlaceHolder1_DataList_xxk1">
      <tr><td colspan="7">获取学分情况：</td></tr>
      <tr><td>讲座类别</td><td>报名次数</td><td>缺勤次数</td><td>听取次数</td><td>获得学分</td></tr>
      <tr><td>示例讲坛</td><td>5</td><td>1</td><td>4</td><td>0.5</td></tr>
    </table>
    <table>
      <tr><td colspan="4">示例讲座学分认定方式</td></tr>
      <tr><td rowspan="2">讲座类别</td><td colspan="2">听取次数对应获得学分数</td><td rowspan="2">认定类型</td></tr>
      <tr><td>1至3次</td><td>4至7次</td></tr>
      <tr><td>示例讲坛</td><td>0</td><td>0.5</td><td>任意类</td></tr>
      <tr><td colspan="4">请留意登记时间。</td></tr>
    </table>
  ''';

  static const registrationButton =
      r'ctl00$ContentPlaceHolder1$DataList_mt$ctl02$Button_bm';
  static const cancellationButton =
      r'ctl00$ContentPlaceHolder1$DataList_mt$ctl02$Button_cancel';

  static const registrationHtml =
      '''
    <form id="form1" action="./jxjt_cszt.aspx?id=LECTURE-IDENTIFIER">
      <input type="hidden" name="__VIEWSTATE" value="fixture-state">
      <input type="hidden" name="__EVENTVALIDATION" value="fixture-validation">
      <input type="hidden" name="__VIEWSTATEGENERATOR" value="fixture-generator">
      <table id="ContentPlaceHolder1_DataList_mt">
        <tr><td>报名 / 取消报名</td><td>讲座类别</td><td>期号</td>
          <td>讲座题目</td><td>主讲人</td><td>时间</td><td>地点</td>
          <td>报名时间</td><td>剩余名额</td></tr>
        <tr><td><input type="submit" name="$registrationButton" value="确定报名"></td>
          <td>科技</td><td>36</td><td>人工智能与校园生活</td><td>李老师</td>
          <td>2026-11-05 19:30</td><td>旗山校区图书馆报告厅</td>
          <td>2026-11-01 12:00</td><td>20</td></tr>
      </table>
      <table id="ContentPlaceHolder1_DataList_xxk"></table>
    </form>
  ''';

  static const registeredHtml = '''
    <table id="ContentPlaceHolder1_DataList_xxk">
      <tr><td colspan="7">&nbsp;</td></tr>
      <tr><td colspan="7">已报名讲座</td></tr>
      <tr><td>类别</td><td>期数</td><td>题目</td><td>主讲人</td>
        <td>时间</td><td>地点</td><td>听取讲座情况</td></tr>
      <tr style="background:white">
        <td>科技</td><td>36</td><td>人工智能与校园生活</td><td>李老师</td>
        <td>2026-11-05&nbsp;&nbsp;19：30</td>
        <td>旗山校区图书馆报告厅</td><td>已听取</td>
      </tr>
    </table>
  ''';

  static String cancellableHtml({
    String action = './jxjt_cszt.aspx?id=LECTURE-IDENTIFIER',
  }) =>
      '''
    <form id="form1" action="$action">
      <input type="hidden" name="__VIEWSTATE" value="fixture-state">
      <input type="hidden" name="__EVENTVALIDATION" value="fixture-validation">
      <input type="hidden" name="__VIEWSTATEGENERATOR" value="fixture-generator">
      <table id="ContentPlaceHolder1_DataList_mt">
        <tr><td>报名 / 取消报名</td><td>讲座类别</td><td>期号</td>
          <td>讲座题目</td><td>主讲人</td><td>时间</td><td>地点</td>
          <td>报名时间</td><td>剩余名额</td></tr>
        <tr><td><input type="submit" name="$cancellationButton" value="取消报名"></td>
          <td>科技</td><td>36</td><td>人工智能与校园生活</td><td>李老师</td>
          <td>2026-11-05 19:30</td><td>旗山校区图书馆报告厅</td>
          <td>2026-11-01 12:00</td><td>20</td></tr>
      </table>
      <table id="ContentPlaceHolder1_DataList_xxk">
        <tr><td>科技</td><td>36</td><td>人工智能与校园生活</td><td>李老师</td>
          <td>2026-11-05 19:30</td><td>旗山校区图书馆报告厅</td><td>未听取</td></tr>
      </table>
    </form>
  ''';

  String lecturesHtml = registeredHtml;
  String? lecturePostHtml;
  String? lecturesHtmlAfterPost;
  bool encodeGbk = false;
  bool failLectureRequests = false;
  Future<ResponseBody>? nextLectureResponse;
  final requests = <RequestOptions>[];

  List<RequestOptions> get lectureRequests => requests
      .where((request) => request.uri.path.endsWith('/jxjt_cszt.aspx'))
      .toList();

  ResponseBody htmlResponse(String body) => encodeGbk
      ? ResponseBody.fromBytes(
          gbk.encode(body),
          200,
          headers: {
            Headers.contentTypeHeader: ['text/html; charset=gbk'],
          },
        )
      : ResponseBody.fromString(
          body,
          200,
          headers: {
            Headers.contentTypeHeader: ['text/html; charset=utf-8'],
          },
        );

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final path = options.uri.path;
    ResponseBody redirect(String location) => ResponseBody.fromString(
      '',
      302,
      headers: {
        'location': [location],
        'set-cookie': ['ASP.NET_SessionId=lecture-fixture; Path=/; HttpOnly'],
      },
    );

    if (path.endsWith('/logincheck.asp')) {
      return redirect(
        '/loginchk_xs.aspx?token=fixture-token&id=fixture-id&num=fixture-num',
      );
    }
    if (path.endsWith('/SSOLogin')) {
      return ResponseBody.fromString(
        '{"code":200}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (path.endsWith('/loginchk_xs.aspx')) {
      return redirect('/index.aspx?id=LECTURE-IDENTIFIER');
    }
    if (path.endsWith('/StudentInformation.aspx')) {
      return htmlResponse(
        '<span id="ContentPlaceHolder1_LB_xh">20230001</span>',
      );
    }
    if (path.endsWith('/jxjt_cszt.aspx')) {
      if (failLectureRequests) {
        throw DioException.connectionError(
          requestOptions: options,
          reason: 'Fixture connection failure',
        );
      }
      if (options.method == 'POST') {
        final post = lecturePostHtml;
        if (post == null) throw StateError('Unexpected fixture registration');
        if (lecturesHtmlAfterPost case final html?) lecturesHtml = html;
        return htmlResponse(post);
      }
      final pending = nextLectureResponse;
      if (pending != null) {
        nextLectureResponse = null;
        return pending;
      }
      return htmlResponse(lecturesHtml);
    }
    throw StateError('Unexpected fixture request: ${options.uri}');
  }

  @override
  void close({bool force = false}) {}
}
