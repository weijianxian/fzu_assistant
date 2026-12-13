import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/course.dart';
import 'package:fzu_assistant/model/custom_course.dart';
import 'package:fzu_assistant/model/exam_room.dart';
import 'package:fzu_assistant/screen/schedule/widgets/course_card.dart';
import 'package:fzu_assistant/screen/schedule/widgets/schedule_grid.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';

Course _course(String id, int start, int end) => CustomCourse(
  id: id,
  account: 'student',
  term: '202601',
  name: '课程$id',
  teacher: '教师$id',
  location: '教室$id',
  startClass: start,
  endClass: end,
  startWeek: 1,
  endWeek: 18,
  weekday: 1,
).toCourse();

Future<void> _showGrid(
  WidgetTester tester,
  Size size,
  List<Course> courses, {
  List<ExamRoomInfo> exams = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final settings = AppSettings();
  addTearDown(settings.dispose);
  addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
  await tester.pumpWidget(
    AppSettingsProvider(
      settings: settings,
      child: MaterialApp(
        locale: const Locale('zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ScheduleGrid(
            term: '202601',
            courses: courses,
            examRooms: exams,
            week: 1,
            firstMonday: DateTime(2026, 8, 31),
            now: DateTime(2026, 8, 31),
            onRefresh: () async {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _option(String title) => find.widgetWithText(ListTile, title);

Future<void> _dismiss(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  expect(find.byType(ListTile), findsNothing);
}

void main() {
  for (final size in [const Size(390, 844), const Size(844, 390)]) {
    testWidgets('午休、课前和晚课后考试仍有可见卡片，时间反向的旧记录跳过 $size', (tester) async {
      await _showGrid(
        tester,
        size,
        [],
        exams: [
          for (final time in [
            '07:30-08:15',
            '12:30-13:30',
            '21:45-22:15',
            '13:30-12:30',
          ])
            ExamRoomInfo(
              courseName: '英语',
              credit: '2',
              teacher: '',
              date: '2026年8月31日',
              time: time,
              location: '考场',
            ),
        ],
      );
      final cards = find.byType(CourseCard);
      expect(cards, findsNWidgets(3));
      for (final card in [cards.first, cards.at(1), cards.last]) {
        expect(tester.getSize(card).isEmpty, isFalse);
      }
      expect(find.textContaining('12:30 – 13:30'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('完全重叠时可分别打开两门自定义课，取消后回到原网格 $size', (tester) async {
      await _showGrid(tester, size, [_course('甲', 1, 2), _course('乙', 1, 2)]);
      final cards = find.byType(CourseCard);
      final rect = tester.getRect(cards.last);
      expect(tester.getRect(cards.first), rect);

      for (final id in ['甲', '乙']) {
        await tester.tap(cards.last);
        await tester.pumpAndSettle();
        expect(_option('课程甲'), findsOneWidget);
        expect(_option('课程乙'), findsOneWidget);
        expect(find.text('教师'), findsNothing);
        await tester.tap(_option('课程$id'));
        await tester.pumpAndSettle();
        expect(find.text('教师$id'), findsOneWidget);
        expect(_option('教师'), findsOneWidget);
        await _dismiss(tester);
      }
      await tester.tapAt(rect.center);
      await tester.pumpAndSettle();
      await _dismiss(tester);
      expect(tester.getRect(cards.last), rect);
    });

    testWidgets('部分重叠只在交集选择，独占节次直接打开对应详情 $size', (tester) async {
      await _showGrid(tester, size, [_course('甲', 1, 2), _course('乙', 2, 3)]);
      final cards = find.byType(CourseCard);
      final first = tester.getRect(cards.first);
      final second = tester.getRect(cards.last);
      final overlap = first.intersect(second);
      await tester.tapAt(overlap.center);
      await tester.pumpAndSettle();
      expect(_option('课程甲'), findsOneWidget);
      expect(_option('课程乙'), findsOneWidget);
      await _dismiss(tester);

      for (final (rect, id) in [(first, '甲'), (second, '乙')]) {
        await tester.tapAt(rect.center * 2 - overlap.center);
        await tester.pumpAndSettle();
        expect(find.text('教师$id'), findsOneWidget);
        await _dismiss(tester);
      }
    });

    testWidgets('从冲突区域拖动仍可滚动课表 $size', (tester) async {
      final landscape = size.width > size.height;
      await _showGrid(tester, landscape ? size : const Size(320, 480), [
        _course('甲', 1, 2),
        _course('乙', 1, 2),
      ]);
      final card = find.byType(CourseCard).last;
      final before = tester.getCenter(card);
      await tester.timedDragFrom(
        before,
        landscape ? const Offset(-80, 0) : const Offset(0, -80),
        const Duration(milliseconds: 300),
      );
      await tester.pumpAndSettle();
      final change = tester.getCenter(card) - before;
      expect(landscape ? change.dx : change.dy, lessThan(-20));
      expect(find.byType(ListTile), findsNothing);
    });
  }

  testWidgets('考试覆盖课程时，两者均可选并展示各自详情', (tester) async {
    await _showGrid(
      tester,
      const Size(390, 844),
      [_course('甲', 1, 2)],
      exams: const [
        ExamRoomInfo(
          courseName: '英语',
          credit: '2',
          teacher: '',
          date: '2026年8月31日',
          time: '08:20-10:00',
          location: '考场',
        ),
      ],
    );
    await tester.tap(find.byType(CourseCard).last);
    await tester.pumpAndSettle();
    expect(_option('课程甲'), findsOneWidget);
    await tester.tap(_option('[考试]英语'));
    await tester.pumpAndSettle();
    expect(find.text('2026年8月31日 08:20-10:00'), findsOneWidget);
    expect(find.text('我不想上'), findsNothing);
  });
}
