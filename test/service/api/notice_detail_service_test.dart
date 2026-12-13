import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/model/notice.dart';
import 'package:fzu_assistant/service/api/notice_detail_service.dart';
import 'package:html/parser.dart' as html;

final source = Uri.parse('https://jwch.fzu.edu.cn/info/1036/14907.htm');

String article(String body, {String attachments = ''}) =>
    '''<div class="xl_main">
  <div class="xl_tit"><h4>期末考试安排</h4></div>
  <div class="xl_sj">发布时间 <a href="#">大</a></div>
  <div id="detailCon"><div class="TRS_Editor"><div id="vsb_content">
  <div class="v_news_content">$body</div></div></div></div>
  $attachments <div class="xl_btn"><a href="javascript:print()">打印</a></div>
  </div><nav><a href="14906.htm">下一篇</a></nav>''';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.reply);
  final ResponseBody Function(RequestOptions) reply;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return reply(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('list URLs preserve static, JSP, paginated and other official sources', () {
    NoticeInfo? row(String href, {String page = 'jxtz.htm'}) =>
        NoticeInfo.fromListLink(
          page: Uri.parse('https://jwch.fzu.edu.cn/$page'),
          href: href,
          title: '考试安排',
          date: '2026-11-13',
          department: '教务处',
        );
    final first = row('info/1036/14907.htm')!;
    expect(first.url, source.toString());
    expect((first.wbTreeId, first.wbNewsId), ('1036', '14907'));
    expect(row('../info/1036/14907.htm', page: 'jxtz/170.htm')!.url, first.url);
    const jsp =
        'content.jsp?urltype=news.NewsContentUrl&wbtreeid=1039&wbnewsid=14924';
    expect(row(jsp)!.url, 'https://jwch.fzu.edu.cn/$jsp');
    expect(row(jsp)!.wbNewsId, '14924');
    final other = row('//www.fzu.edu.cn/info/1036/14907.htm')!;
    expect(other.url, 'https://www.fzu.edu.cn/info/1036/14907.htm');
    expect(other.wbNewsId, isEmpty);
    for (final invalid in ['', '#', 'javascript:print()', 'file:///a']) {
      expect(row(invalid), isNull);
    }
  });

  test(
    'scopes paragraphs, list numbering and actionable links to the notice',
    () {
      final doc = html.parse(
        article(
          '''
      <p><br></p><p>请各<span>学院</span><br>查看考表。</p>
      <ol start="2"><li><p>领取材料</p><ul><li>学生证</li></ul></li>
      <li value="5">到场</li></ol>
      <p><a href="related.htm">相关安排</a>及<a href="javascript:noop()">说明</a></p>
      <script>正文外代码</script><p hidden>隐藏</p>
      ''',
          attachments: '''<p><ul><li>附件【<a href="/system/_content/download.jsp?x=1&amp;y=2">考表.xlsx</a>】
      已下载<span><script>getClickTimes()</script></span>次</li></ul></p>''',
        ),
      );
      final result = NoticeDetailService.parse(doc, source)!;
      expect(result.title, '期末考试安排');
      expect(result.paragraphs, [
        '请各学院',
        '查看考表。',
        '2. 领取材料',
        '• 学生证',
        '5. 到场',
        '相关安排及说明',
      ]);
      expect(result.links, [
        (url: source.resolve('related.htm'), label: '相关安排', attachment: false),
        (
          url: source.resolve('/system/_content/download.jsp?x=1&y=2'),
          label: '考表.xlsx',
          attachment: true,
        ),
      ]);
      expect(result.hasMedia, isFalse);
    },
  );

  test('unknown, login and image-only pages require the original', () {
    for (final markup in [
      '<h4>登录</h4><p>统一身份认证</p>',
      '<div class="xl_main"><h4>栏目</h4><footer>友情链接</footer></div>',
      article('<p>&nbsp;</p><img src="/guide.png">'),
    ]) {
      expect(NoticeDetailService.parse(html.parse(markup), source), isNull);
    }
    final partial = NoticeDetailService.parse(
      html.parse(article('<p>时间见表</p><table><tr><td>9:00</td></tr></table>')),
      source,
    )!;
    expect(partial.paragraphs, ['时间见表']);
    expect(partial.hasMedia, isTrue);
    final linkOnly = NoticeDetailService.parse(
      html.parse(
        article(
          '',
          attachments: '<ul><li><a href="/system/_content/download.jsp?f=1">附件</a></li></ul>',
        ),
      ),
      source,
    )!;
    expect(linkOnly.links.single.label, '附件');
  });

  test('public requests follow only article redirects and never fetch links or attach credentials', () async {
    final adapter = _Adapter((request) {
      if (request.uri == source) {
        return ResponseBody.fromString(
          '',
          302,
          headers: {
            'location': ['../1040/14929.htm'],
            'set-cookie': ['session=ignore'],
          },
        );
      }
      return ResponseBody.fromString(
        article('<p><a href="form.htm">报名</a></p>'),
        200,
      );
    });
    final result = await NoticeDetailService.fetch(
      source.toString(),
      adapter: adapter,
    );
    expect(result!.links.single.url, source.resolve('../1040/form.htm'));
    expect(adapter.requests.map((request) => request.uri), [
      source,
      source.resolve('../1040/14929.htm'),
    ]);
    for (final request in adapter.requests) {
      expect(request.followRedirects, isFalse);
      expect(
        request.headers.keys.map((key) => key.toLowerCase()),
        isNot(contains('cookie')),
      );
      expect(
        request.headers.keys.map((key) => key.toLowerCase()),
        isNot(contains('authorization')),
      );
    }
  });

  test(
    'other sources and downloads are left to the user even after redirects',
    () async {
      for (final target in [
        'https://sso.fzu.edu.cn/login',
        '/system/_content/download.jsp?id=1',
        'https://www.fzu.edu.cn/info/1036/14907.htm',
      ]) {
        final adapter = _Adapter(
          (_) => ResponseBody.fromString(
            '',
            302,
            headers: {
              'location': [target],
            },
          ),
        );
        expect(
          await NoticeDetailService.fetch(
            source.resolve(target).toString(),
            adapter: adapter,
          ),
          isNull,
        );
        expect(adapter.requests, isEmpty);
        expect(
          await NoticeDetailService.fetch(source.toString(), adapter: adapter),
          isNull,
        );
        expect(adapter.requests, hasLength(1));
      }
    },
  );
}
