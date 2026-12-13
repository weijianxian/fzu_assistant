import 'dart:async';
import 'dart:typed_data';

import 'package:charset/charset.dart';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/common/utils/cache_helper.dart';
import 'package:fzu_assistant/constants/sp_keys.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/screen/my/calendar/calendar_page.dart';
import 'package:fzu_assistant/service/api/academic_calendar_service.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fixtures/lectures_fixture.dart';
import '../fixtures/reminder_channel.dart';

const _termId = '2026012026083120270124';
const _previousId = '2025022026022320260705';
const _calendar =
    '''
  当前学期：202601<select name="xq">
    <option value="$_termId">秋季</option>
    <option value="$_previousId">春季</option>
  </select>
''';

String _events(String text) =>
    '<table></table><table><tr><td>$text</td></tr></table>';

class _CalendarAdapter extends LecturesFixtureAdapter {
  String calendar = _calendar;
  String events = _events('9月1日为开学');
  Completer<String>? nextCalendar;
  Completer<String>? nextEvents;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (!options.uri.path.endsWith('/xl.asp')) {
      return super.fetch(options, requestStream, cancelFuture);
    }
    requests.add(options);
    if (options.method == 'GET') {
      final pending = nextCalendar;
      nextCalendar = null;
      final html = pending == null ? calendar : await pending.future;
      return ResponseBody.fromBytes(gbk.encode(html), 200);
    }
    final pending = nextEvents;
    nextEvents = null;
    final html = pending == null ? events : await pending.future;
    return ResponseBody.fromBytes(gbk.encode(html), 200);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final api = ApiClient.instance;
  late HttpClientAdapter original;
  late _CalendarAdapter adapter;
  late AcademicCalendarService service;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({
      'fzu_username': '20230001',
      'fzu_password': 'fixture-only',
    });
    mockReminderChannel();
    original = api.dio.httpClientAdapter;
    adapter = _CalendarAdapter();
    api.dio.httpClientAdapter = adapter;
    await api.login('20230001', 'fixture-only', '1234');
    adapter.requests.clear();
    service = AcademicCalendarService();
  });

  tearDown(() async {
    await api.clearSession();
    api.dio.httpClientAdapter = original;
  });

  Future<void> showCalendar(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final settings = AppSettings();
    addTearDown(settings.dispose);
    addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
    await tester.pumpWidget(
      AppSettingsProvider(
        settings: settings,
        child: const MaterialApp(
          locale: Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CalendarPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> refresh(WidgetTester tester) async {
    final indicator = tester.state<RefreshIndicatorState>(
      find.byType(RefreshIndicator),
    );
    unawaited(indicator.show());
    await tester.pumpAndSettle();
  }

  testWidgets('恢复缓存会话后校历可展开并刷新，始终使用已有校历和日程', (tester) async {
    await tester.runAsync(() async {
      await service.loadOrFetchCalendar();
      await service.loadOrFetchTermEvents(_termId);
      expect(await api.restoreCachedSession(), isTrue);
    });
    expect(api.userId, isNull);
    expect(api.usingCachedSession.value, isTrue);
    adapter.requests.clear();
    await showCalendar(tester);
    expect(find.textContaining('未登录'), findsNothing);
    expect(find.textContaining('更新于'), findsNothing);
    expect(find.byType(ExpansionTile), findsNWidgets(2));
    await tester.tap(find.byType(ExpansionTile).first);
    await tester.pumpAndSettle();
    expect(find.text('开学'), findsOneWidget);
    await refresh(tester);
    expect(find.text('开学'), findsOneWidget);
    expect(find.textContaining('更新于'), findsNothing);
    expect(adapter.requests, isEmpty);
  });

  testWidgets('校历缓存中学期号被截断时重新获取有效数据', (tester) async {
    await tester.runAsync(() async {
      final calendar = await service.loadOrFetchCalendar();
      await CacheHelper.saveMap(SpKeys.cacheSchoolCalendar, {
        'currentTerm': '202601',
        'terms': [
          {...calendar.terms.first.toJson(), 'term': '2026'},
        ],
      });
    });
    adapter.requests.clear();
    await showCalendar(tester);
    expect(adapter.requests.single.method, 'GET');
    expect(find.byType(ExpansionTile), findsNWidgets(2));
    expect(find.text('2026–2027 学年 第1学期'), findsOneWidget);
  });

  testWidgets('在线进入先显示缓存，后台获取新学期成功才显示更新时间', (tester) async {
    await tester.runAsync(service.loadOrFetchCalendar);
    adapter.requests.clear();
    final delayed = adapter.nextCalendar = Completer<String>();
    await showCalendar(tester);
    expect(adapter.requests.single.method, 'GET');
    expect(find.byType(ExpansionTile), findsNWidgets(2));
    expect(find.textContaining('更新于'), findsNothing);
    delayed.complete('''
      当前学期：202602<select name="xq">
        <option value="2026022027022220270704">新学期</option>
      </select>
    ''');
    await tester.pumpAndSettle();
    expect(find.byType(ExpansionTile), findsOneWidget);
    expect(find.text('2026–2027 学年 第2学期'), findsOneWidget);
    expect(find.textContaining('更新于'), findsOneWidget);
    expect((await service.loadOrFetchCalendar()).currentTerm, '202602');
    expect(adapter.requests, hasLength(1));
  });

  testWidgets('后台刷新失败保留校历且不显示打开时间，重试后显示更新时间', (tester) async {
    await tester.runAsync(service.loadOrFetchCalendar);
    adapter.requests.clear();
    adapter.calendar = '<p>维护中</p>';
    await showCalendar(tester);
    expect(adapter.requests.single.method, 'GET');
    expect(find.byType(ExpansionTile), findsNWidgets(2));
    expect(find.textContaining('更新于'), findsNothing);
    adapter.calendar = _calendar;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('重试'), findsNothing);
    expect(find.textContaining('更新于'), findsOneWidget);
    expect(adapter.requests, hasLength(2));
  });

  testWidgets('下拉刷新先完成时，迟到的后台响应不能覆盖页面和校历缓存', (tester) async {
    await tester.runAsync(service.loadOrFetchCalendar);
    final delayed = adapter.nextCalendar = Completer<String>();
    await showCalendar(tester);
    expect(adapter.nextCalendar, isNull);
    adapter.calendar = _calendar.replaceFirst('当前学期：202601', '当前学期：202502');
    await refresh(tester);
    delayed.complete(_calendar);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(ExpansionTile).last,
        matching: find.text('当前'),
      ),
      findsOneWidget,
    );
    expect((await service.loadOrFetchCalendar()).currentTerm, '202502');
  });

  test('HTTP 200 维护页、残缺日程表和错误学期均不能覆盖有效缓存', () async {
    final initial = await service.loadOrFetchTermEvents(_termId);
    expect(initial.events.single.name, '开学');
    for (final html in [
      '<html><body>系统临时维护</body></html>',
      '<table></table><table></table>',
      '<table></table><table><tr></tr></table>',
      '<select name="xq"><option selected value="$_previousId">春季</option></select>'
          '${_events('2月23日为春季开学')}',
    ]) {
      adapter.events = html;
      await expectLater(
        service.loadOrFetchTermEvents(_termId, useCache: false),
        throwsFormatException,
      );
      final cached = await service.loadOrFetchTermEvents(_termId);
      expect(cached.toJson(), initial.toJson());
    }
  });

  test('可识别的历史学期空日程和非标准文本仍可读取', () async {
    adapter.events =
        '<select name="xq"><option selected value="$_previousId">春季</option></select>';
    final empty = await service.loadOrFetchTermEvents(_previousId);
    expect(empty.events, isEmpty);
    adapter.events = _events('校庆活动；9月1日至9月3日为新生报到');
    final events = await service.loadOrFetchTermEvents(_termId);
    expect(events.events.first.name, '校庆活动');
    expect(events.events.last.name, '新生报到');
    expect(events.events.last.endDate, '9月3日');
  });

  testWidgets('下拉更新学期和展开日程，失败保留旧日程并支持单独重试', (tester) async {
    await showCalendar(tester);
    await tester.tap(find.byType(ExpansionTile).first);
    await tester.pumpAndSettle();
    expect(find.text('开学'), findsOneWidget);
    adapter.requests.clear();
    adapter.events = _events('9月2日为报到');
    adapter.calendar = _calendar.replaceFirst('当前学期：202601', '当前学期：202502');
    await refresh(tester);
    expect(
      adapter.requests.map((r) => r.method),
      unorderedEquals(['GET', 'POST']),
    );
    expect(
      adapter.requests.singleWhere((r) => r.method == 'POST').data['xq'],
      _termId,
    );
    expect((await service.loadOrFetchCalendar()).currentTerm, '202502');
    expect(find.text('开学'), findsNothing);
    expect(find.text('报到'), findsOneWidget);
    adapter.events = '<p>维护中</p>';
    await refresh(tester);
    expect(find.text('报到'), findsOneWidget);
    expect(find.textContaining('加载失败'), findsOneWidget);
    expect(find.text('本学期暂无日程'), findsNothing);
    adapter.requests.clear();
    adapter.events = _events('9月3日为注册');
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(adapter.requests.single.method, 'POST');
    expect(find.text('注册'), findsOneWidget);
    expect(find.text('重试'), findsNothing);
    expect(
      (await service.loadOrFetchTermEvents(_termId)).events.single.name,
      '注册',
    );
  });

  testWidgets('首次展开的旧响应晚于下拉刷新时，页面与缓存都保留新日程', (tester) async {
    await showCalendar(tester);
    final delayed = adapter.nextEvents = Completer<String>();
    await tester.tap(find.byType(ExpansionTile).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(adapter.nextEvents, isNull);
    adapter.events = _events('9月5日为新日程');
    await refresh(tester);
    expect(find.text('新日程'), findsOneWidget);
    delayed.complete(_events('9月1日为旧日程'));
    await tester.pumpAndSettle();
    expect(find.text('旧日程'), findsNothing);
    expect(find.text('新日程'), findsOneWidget);
    expect(
      (await service.loadOrFetchTermEvents(_termId)).events.single.name,
      '新日程',
    );
  });
}
