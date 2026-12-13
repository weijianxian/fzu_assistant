import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/notice.dart';
import 'package:fzu_assistant/router/app_router.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/toolbox/notice/notice_detail_page.dart';
import 'package:fzu_assistant/screen/toolbox/notice/notice_page.dart';
import 'package:fzu_assistant/service/api/api_client.dart';

const notice = NoticeInfo(
  title: '列表标题',
  url: 'https://jwch.fzu.edu.cn/info/1036/14907.htm',
  date: '2026-11-13',
  department: '教务处',
  wbTreeId: '1036',
  wbNewsId: '14907',
);

Widget app(Widget page) => MaterialApp(
  locale: const Locale('zh'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  onGenerateRoute: AppRouter.onGenerateRoute,
  home: page,
);

void main() {
  testWidgets('通知首次失败可重试，刷新纠正总页数，翻页失败保留原页并重试目标页', (tester) async {
    final requests = <String>[];
    var fail = true;
    var pages = 3;
    final interceptor = InterceptorsWrapper(
      onRequest: (options, handler) {
        requests.add(options.uri.path);
        handler.resolve(
          Response(
            requestOptions: options,
            statusCode: fail ? 503 : 200,
            data: utf8.encode('''
            <span class="p_pages"><a>$pages</a></span>
            <div class="box-gl clearfix"><ul class="list-gl"><li>
              <span class="doclist_time">2026-11-13</span>
              <a href="/info/1036/14907.htm">${options.uri.path} 通知</a>
            </li></ul></div>
          '''),
          ),
        );
      },
    );
    final interceptors = ApiClient.instance.dio.interceptors;
    interceptors.insert(0, interceptor);
    addTearDown(() => interceptors.remove(interceptor));
    await tester.pumpWidget(app(const NoticePage()));
    await tester.pumpAndSettle();
    expect(find.textContaining('503'), findsOneWidget);
    expect(find.text('1 / 1'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsNothing);
    expect(find.byType(RefreshIndicator), findsOneWidget);
    fail = false;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 3'), findsOneWidget);
    pages = 4;
    final refresh = tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pumpAndSettle();
    await refresh;
    expect(find.text('1 / 4'), findsOneWidget);
    fail = true;
    await tester.tap(find.byIcon(Icons.chevron_right).last);
    await tester.pumpAndSettle();
    expect(find.text('/jxtz.htm 通知'), findsOneWidget);
    expect(find.text('1 / 4'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
    fail = false;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 4'), findsOneWidget);
    expect(find.text('/jxtz/3.htm 通知'), findsOneWidget);
    expect(requests.skip(3), ['/jxtz/3.htm', '/jxtz/3.htm']);
    expect(find.text('重试'), findsNothing);
  });

  testWidgets('list opens a native child route and keeps its page on back', (
    tester,
  ) async {
    final requests = <Uri>[];
    final list = InterceptorsWrapper(
      onRequest: (options, handler) {
        requests.add(options.uri);
        handler.resolve(
          Response(
            requestOptions: options,
            statusCode: 200,
            data: utf8.encode('''
        <span class="p_pages"><a>3</a></span>
        <div class="box-gl clearfix"><ul class="list-gl"><li>
        <span class="doclist_time">2026-11-13</span>【教务处】
        <a href="//www.fzu.edu.cn/info/1036/14907.htm">转发校内通知</a>
        </li></ul></div>'''),
          ),
        );
      },
    );
    final interceptors = ApiClient.instance.dio.interceptors;
    interceptors.insert(0, list);
    addTearDown(() => interceptors.remove(list));
    await tester.pumpWidget(app(const NoticePage()));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.chevron_right).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('转发校内通知'));
    await tester.pumpAndSettle();
    expect(find.byType(NoticeDetailPage), findsOneWidget);
    final detail = tester.widget<NoticeDetailPage>(
      find.byType(NoticeDetailPage),
    );
    expect(detail.notice.url, 'https://www.fzu.edu.cn/info/1036/14907.htm');
    expect(find.text('查看原文'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
    expect(requests.map((url) => url.path), ['/jxtz.htm', '/jxtz/2.htm']);
  });

  testWidgets('native article and attachments wait for an explicit tap', (
    tester,
  ) async {
    final opened = <Uri>[];
    final attachment = Uri.parse(
      'https://jwch.fzu.edu.cn/system/_content/download.jsp?id=1',
    );
    await tester.pumpWidget(
      app(
        NoticeDetailPage(
          notice: notice,
          load: (_) async => NoticeDetail(
            '详情标题',
            ['通知正文', '• 第一项'],
            [(url: attachment, label: '安排.xlsx', attachment: true)],
            false,
          ),
          openLink: (url) async {
            opened.add(url);
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('详情标题'), findsOneWidget);
    expect(find.text('通知正文'), findsOneWidget);
    expect(find.text('• 第一项'), findsOneWidget);
    expect(opened, isEmpty);
    await tester.tap(find.text('安排.xlsx'));
    await tester.tap(find.text('查看原文'));
    expect(opened, [attachment, Uri.parse(notice.url)]);
  });

  testWidgets('unrecognized content keeps source title and original link', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        NoticeDetailPage(
          notice: notice,
          load: (_) async => null,
          openLink: (_) async => false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(notice.title), findsOneWidget);
    final l10n = AppLocalizations.of(
      tester.element(find.byType(NoticeDetailPage)),
    )!;
    expect(find.text(l10n.noticeReadAtSource), findsOneWidget);
    expect(find.text(l10n.noNoticeData), findsNothing);
    await tester.tap(find.text('查看原文'));
    await tester.pump();
    expect(find.text('无法打开链接'), findsOneWidget);
  });

  testWidgets('the original public article opens without either session', (
    tester,
  ) async {
    RouteSettings? opened;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: NoticeDetailPage(notice: notice, load: (_) async => null),
        onGenerateRoute: (route) {
          opened = route;
          return MaterialPageRoute<void>(builder: (_) => const Scaffold());
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('查看原文'));
    await tester.pumpAndSettle();
    expect(opened!.name, AppRoutes.webview);
    final args = opened!.arguments as WebViewArgs;
    expect(args.url, notice.url);
    expect(args.injectCookies, isFalse);
    expect(args.injectSsoCookies, isFalse);
  });

  testWidgets('network error offers retry and original', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      app(
        NoticeDetailPage(
          notice: notice,
          load: (_) async {
            if (++attempts == 1) throw Exception('offline');
            return const NoticeDetail('详情标题', ['已载入'], [], false);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('offline'), findsOneWidget);
    expect(find.text('查看原文'), findsOneWidget);
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('已载入'), findsOneWidget);
  });
}
