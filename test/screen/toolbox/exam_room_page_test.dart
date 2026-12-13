import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/common/utils/cache_helper.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/screen/toolbox/exam_room/exam_room_page.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../fixtures/reminder_channel.dart';
import '../../service/api/exam_rooms_fetch_test.dart' show ExamAdapter;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final api = ApiClient.instance;
  final zh = lookupAppLocalizations(const Locale('zh'));
  final originalAdapter = api.dio.httpClientAdapter;
  late ExamAdapter adapter;
  late AppSettings settings;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    mockReminderChannel();
    settings = AppSettings();
    adapter = ExamAdapter();
    api.dio.httpClientAdapter = adapter;
    await api.login('20230001', 'fixture', '1234');
    adapter.requests.clear();
    final cache = api.captureSession().cache;
    await CacheHelper.saveForKey(cache.exams, '202502', [
      {'courseName': '旧版考场'},
    ]);
    await CacheHelper.saveForKey(cache.exams, '202601', {
      'rooms': [
        {'courseName': '上次查询'},
      ],
      'updatedAt': DateTime(2025, 9, 1, 9).millisecondsSinceEpoch,
    });
    await CacheHelper.saveForKey(cache.courses, '202601', {
      'courses': [
        {'name': '夜间更新'},
      ],
      'updatedAt': DateTime(2025, 9, 1, 23, 15).millisecondsSinceEpoch,
    });
  });

  tearDown(() async {
    await api.clearSession();
    api.dio.httpClientAdapter = originalAdapter;
    settings.dispose();
  });

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      AppSettingsProvider(
        settings: settings,
        child: const MaterialApp(
          locale: Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ExamRoomPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('缓存模式使用较新课表的更新时间，旧版考场不虚构时间', (tester) async {
    api.usingCachedSession.value = true;
    await open(tester);
    expect(find.text('夜间更新'), findsOneWidget);
    expect(find.text(zh.dataUpdatedAt('2025-09-01 23:15')), findsOneWidget);
    settings.selectedSemesterKey.value = '202502';
    await tester.pumpAndSettle();
    expect(find.text('旧版考场'), findsOneWidget);
    expect(find.textContaining('更新于'), findsNothing);
    expect(adapter.requests, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('离线自动选择跳过缺少课程名称的考场，显式选择损坏学期可重试', (tester) async {
    api.usingCachedSession.value = true;
    await tester.runAsync(
      () => CacheHelper.saveForKey(api.captureSession().cache.exams, '202602', [
        {'location': '东1'},
      ]),
    );
    await open(tester);
    expect(find.text('夜间更新'), findsOneWidget);
    settings.selectedSemesterKey.value = '202602';
    await tester.pumpAndSettle();
    expect(find.text('夜间更新'), findsNothing);
    expect(find.text('重试'), findsOneWidget);
    expect(adapter.requests, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('断网时保留考场和原时间，重试后替换为教务处最新结果', (tester) async {
    adapter.fail = true;
    await open(tester);
    expect(find.text('夜间更新'), findsOneWidget);
    expect(find.text(zh.dataUpdatedAt('2025-09-01 23:15')), findsOneWidget);
    adapter.fail = false;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('高等数学'), findsOneWidget);
    expect(find.text('夜间更新'), findsNothing);
    expect(find.text('重试'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('教务处不再列出手选学期时保留原考场，切回自动后才查询新学期', (tester) async {
    settings.selectedSemesterKey.value = '202502';
    await open(tester);
    expect(find.text('旧版考场'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
    expect(adapter.requests.where((r) => r.method == 'POST'), isEmpty);

    settings.selectedSemesterKey.value = '';
    await tester.pumpAndSettle();
    expect(find.text('高等数学'), findsOneWidget);
    expect(find.text('旧版考场'), findsNothing);
    expect(find.text('重试'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
