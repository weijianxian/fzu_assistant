import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/learning_center.dart';
import 'package:fzu_assistant/router/app_router.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/dev/learning_center_debug_page.dart';
import 'package:fzu_assistant/screen/toolbox/learning_center/learning_center_page.dart';
import 'package:fzu_assistant/screen/toolbox/learning_center/learning_scanner_page.dart';
import 'package:fzu_assistant/screen/toolbox/learning_center/learning_seats_page.dart';
import 'package:fzu_assistant/screen/toolbox/learning_center/learning_available_seats_page.dart';
import 'package:fzu_assistant/screen/toolbox/learning_center/learning_seat_times_page.dart';
import 'package:fzu_assistant/screen/toolbox/learning_center/learning_appointments_page.dart';
import 'package:fzu_assistant/screen/toolbox/toolbox.dart';
import 'package:fzu_assistant/service/api/learning_center_service.dart';
import 'package:fzu_assistant/service/api/sso_service.dart';
import 'package:fzu_assistant/service/auth_storage.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  int statusCode = 200;
  int seatStatus = 0;
  bool checkedIn = false;
  bool inCheckInWindow = false;
  int appointmentStatus = 2;
  int? failedAppointmentPage;
  bool paginatedAppointments = false;
  final requestedPages = <int>[];
  List<Map<String, dynamic>>? seatRows;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final path = options.uri.path;
    final result = <String, dynamic>{'code': '0', 'dataList': []};
    if (path.endsWith('/queryStationStatusByTime')) {
      result['dataList'] =
          seatRows ??
          [
            {
              'id': 1247,
              'spaceName': '796-1',
              'floor': 5,
              'spaceStatus': seatStatus,
            },
          ];
    }
    if (path.endsWith('/querySpaceAppointTime')) {
      result['data'] = {
        'timeDiamondList': [
          {'timeText': '08:00', 'occupy': 0},
          {'timeText': '08:30', 'occupy': 1},
        ],
      };
    }
    if (path.endsWith('/queryMyAppoint')) {
      final page = int.parse(options.data['currentPage'] as String);
      requestedPages.add(page);
      if (page == failedAppointmentPage) {
        return ResponseBody.fromString('unavailable', 503);
      }
      final now = DateTime.now().toUtc();
      final row = {
        'id': 123,
        'spaceName': '796-1',
        'floor': 5,
        'date': learningDate(
          learningBeijingTime(DateTime.now()).add(const Duration(days: 1)),
        ),
        'beginTime': inCheckInWindow ? now.toIso8601String() : '08:00',
        'endTime': inCheckInWindow
            ? now.add(const Duration(hours: 1)).toIso8601String()
            : '10:00',
        'auditStatus': appointmentStatus,
        'sign': checkedIn,
      };
      result['dataList'] = paginatedAppointments
          ? [
              for (var i = 0; i < (page == 3 ? 1 : 30); i++)
                {...row, 'id': 2000 - (page - 1) * 30 - i, 'auditStatus': 4},
            ]
          : [row];
    }
    return ResponseBody.fromString(
      jsonEncode(result),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Widget _app(Widget home, {Locale locale = const Locale('zh')}) => MaterialApp(
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  onGenerateRoute: AppRouter.onGenerateRoute,
  home: home,
);

void main() {
  late _Adapter adapter;
  late HttpClientAdapter original;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await AuthStorage().saveCredentials('academic', 'password');
    await SsoService.instance.saveStudyToken('fake-token');
    original = LearningCenterService.instance.dio.httpClientAdapter;
    adapter = _Adapter();
    LearningCenterService.instance.dio.httpClientAdapter = adapter;
  });
  tearDown(() {
    LearningCenterService.instance.dio.httpClientAdapter = original;
  });

  for (final size in [
    const Size(1000, 650),
    const Size(390, 844),
    const Size(844, 390),
  ]) {
    testWidgets(
      'seat areas support compact navigation, scroll tracking and touch scrubbing at $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        adapter.seatRows = [
          for (var number = 1; number <= 919; number++)
            {
              'id': number,
              'spaceName': '$number',
              'floor': 5,
              'spaceStatus': number % 2,
            },
        ];
        await tester.pumpWidget(
          _app(
            LearningAvailableSeatsPage(
              date: learningDate(
                learningBeijingTime(DateTime.now())
                    .add(const Duration(days: 1)),
              ),
              begin: '08:00',
              end: '10:00',
              floor: '5',
            ),
          ),
        );
        await tester.pumpAndSettle();
        final scrollView = tester.widget<CustomScrollView>(
          find.byType(CustomScrollView),
        );
        final position = scrollView.controller!.position;
        final indexRail = find.byKey(const ValueKey('learning-area-index'));
        expect(tester.getSize(indexRail).width, 32);
        Finder area(String code) => find.byKey(ValueKey('learning-area-$code'));
        void expectSelected(String code) {
          final semantics = tester.widgetList<Semantics>(
            find.ancestor(of: area(code), matching: find.byType(Semantics)),
          );
          expect(
            semantics.any((node) => node.properties.selected == true),
            isTrue,
            reason: '$code should indicate the current area',
          );
        }

        expectSelected('J');
        expect(tester.getSize(area('J')).width, 32);
        final originalExtent = position.maxScrollExtent;
        expect(originalExtent, greaterThan(1000));
        for (final fraction in [0.1, 0.5, 0.9]) {
          position.jumpTo(originalExtent * fraction);
          await tester.pumpAndSettle();
          expect(position.maxScrollExtent, closeTo(originalExtent, 0.1));
        }
        final lastArea = area('M');
        await tester.ensureVisible(lastArea);
        await tester.tap(lastArea);
        await tester.pumpAndSettle();
        expect(find.text('871').hitTestable(), findsOneWidget);
        expectSelected('M');
        final firstArea = area('J');
        await tester.ensureVisible(firstArea);
        await tester.tap(firstArea);
        await tester.pumpAndSettle();
        expect(find.text('1').hitTestable(), findsOneWidget);
        expectSelected('J');
        position.jumpTo(position.maxScrollExtent);
        await tester.pumpAndSettle();
        expectSelected('M');
        position.jumpTo(0);
        await tester.pumpAndSettle();
        expectSelected('J');
        await tester.tap(area('A'));
        await tester.pumpAndSettle();
        expectSelected('A');
        final areaAOffset = position.pixels;
        position.jumpTo(0);
        await tester.pumpAndSettle();
        expectSelected('J');
        position.jumpTo(areaAOffset + 40);
        await tester.pumpAndSettle();
        expectSelected('A');
        position.jumpTo(0);
        await tester.pumpAndSettle();

        final touch = await tester.startGesture(
          tester.getCenter(firstArea),
          kind: PointerDeviceKind.touch,
        );
        await tester.pump();
        await touch.moveTo(tester.getCenter(area('F')));
        await tester.pumpAndSettle();
        expectSelected('F');
        expect(position.pixels, greaterThan(0));
        await touch.moveTo(tester.getCenter(lastArea) + const Offset(0, 40));
        await tester.pumpAndSettle();
        expectSelected('M');
        expect(find.text('871').hitTestable(), findsOneWidget);
        await touch.moveTo(tester.getCenter(firstArea) - const Offset(0, 40));
        await tester.pumpAndSettle();
        expectSelected('J');
        expect(find.text('1').hitTestable(), findsOneWidget);
        await touch.up();
        await tester.pumpAndSettle();
        expect(position.maxScrollExtent, closeTo(originalExtent, 0.1));
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'unsupported scanner opens and closes without calling native camera',
    (tester) async {
      await tester.pumpWidget(
        _app(const LearningScannerPage(appointmentId: '123')),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Android、iOS 或 macOS'), findsOneWidget);
      expect(find.textContaining('现场'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.windows,
      TargetPlatform.linux,
    }),
  );

  testWidgets('signed-out learning center opens SSO login and can return', (
    tester,
  ) async {
    await SsoService.instance.clearStudyToken();
    await tester.pumpWidget(_app(const LearningCenterPage()));
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(
      tester.element(find.byType(LearningCenterPage)),
    )!;
    await tester.tap(find.widgetWithText(FilledButton, l10n.ssoLogin));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('academic'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(LearningCenterPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(400, 800), const Size(1200, 800)]) {
    testWidgets('toolbox opens learning center at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final settings = AppSettings();
      addTearDown(settings.dispose);
      await tester.pumpWidget(
        AppSettingsProvider(
          settings: settings,
          child: _app(const ToolboxPage()),
        ),
      );
      await tester.pumpAndSettle();
      final menu = find
          .descendant(
            of: find.widgetWithText(Scaffold, '工具箱').last,
            matching: find.byType(Scrollable),
          )
          .first;
      // Reveal the campus group if the current width / text scale needs scrolling.
      await tester.scrollUntilVisible(
        find.text('学习中心'),
        250,
        scrollable: menu,
        continuous: true,
      );
      // End the continuous gesture and any ballistic movement before tapping.
      // Added toolbox entries can leave the first built tile below the viewport.
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('学习中心'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('学习中心'));
      await tester.pumpAndSettle();
      expect(find.byType(LearningCenterPage), findsOneWidget);
      expect(find.text('预约座位'), findsOneWidget);
      await tester.tap(find.text('我的预约'));
      await tester.pumpAndSettle();
      expect(find.byType(LearningAppointmentsPage), findsOneWidget);
      final l10n = AppLocalizations.of(
        tester.element(find.byType(LearningAppointmentsPage)),
      )!;
      expect(
        find.text('${l10n.learningSeatLabel('5', '797')} #123'),
        findsOneWidget,
      );
      final date = learningDate(
        learningBeijingTime(DateTime.now()).add(const Duration(days: 1)),
      );
      expect(find.text('$date 08:00–10:00'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets(
    'reservation sends no mutation until confirmation and uses server seat ID',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_app(const LearningSeatsPage()));
      await tester.pumpAndSettle();
      final tomorrow = learningDate(
        learningBeijingTime(DateTime.now()).add(const Duration(days: 1)),
      );
      await tester.tap(find.byTooltip(tomorrow));
      await tester.pumpAndSettle();
      await tester.tap(find.text('08:00'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('10:00'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('查询'));
      await tester.pumpAndSettle();
      expect(find.text('查询').hitTestable(), findsOneWidget);
      await tester.tap(find.text('查询'));
      await tester.pumpAndSettle();
      expect(find.byType(LearningAvailableSeatsPage), findsOneWidget);
      expect(find.byTooltip(tomorrow), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(LearningAvailableSeatsPage), findsNothing);
      expect(find.text('797'), findsNothing);
      final period = find.text('$tomorrow  08:00–10:00');
      expect(
        tester.widget<Text>(period).semanticsLabel,
        contains('开始时间 08:00 · 结束时间 10:00'),
      );
      await tester.ensureVisible(find.text('查询'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('查询'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('797'));
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(tester.element(find.text('797')))!;
      final seat = l10n.learningSeatLabel('5', '797');
      expect(
        tester.getSemantics(find.text('797')).label,
        '$seat · ${l10n.learningAvailable}',
      );
      await tester.tap(find.text('797'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.widgetWithText(AlertDialog, seat), findsOneWidget);
      expect(
        find.widgetWithText(AlertDialog, '$tomorrow 08:00–10:00'),
        findsOneWidget,
      );
      expect(
        adapter.requests.where((r) => r.uri.path.endsWith('/addSpaceAppoint')),
        isEmpty,
      );
      await tester.tap(find.widgetWithText(FilledButton, l10n.learningReserve));
      await tester.pumpAndSettle();
      final request = adapter.requests.singleWhere(
        (r) => r.uri.path.endsWith('/addSpaceAppoint'),
      );
      expect((request.data as Map)['spaceId'], '1247');
      expect((request.data as Map)['date'], tomorrow);
      expect((request.data as Map)['beginTime'], '08:00');
      expect((request.data as Map)['endTime'], '10:00');
      expect(find.byType(LearningAvailableSeatsPage), findsNothing);
      expect(find.byType(LearningSeatsPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'scanner success prevents a second check-in until a fresh list arrives',
    (tester) async {
      adapter.inCheckInWindow = true;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const LearningAppointmentsPage(),
          routes: {AppRoutes.learningScanner: (_) => const SizedBox.shrink()},
        ),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(LearningAppointmentsPage));
      final l10n = AppLocalizations.of(context)!;
      final scan = find.widgetWithText(FilledButton, l10n.learningScanSignIn);
      await tester.tap(scan);
      await tester.pumpAndSettle();
      adapter.failedAppointmentPage = 1;
      Navigator.of(context).pop(true);
      await tester.pumpAndSettle();
      expect(find.text(l10n.learningSignedIn), findsOneWidget);
      expect(tester.widget<FilledButton>(scan).onPressed, isNull);
      adapter.failedAppointmentPage = null;
      adapter.checkedIn = true;
      await tester.tap(find.text(l10n.retry));
      await tester.pumpAndSettle();
      expect(scan, findsNothing);
      final signOut = find.widgetWithText(FilledButton, l10n.learningSignOut);
      expect(tester.widget<FilledButton>(signOut).onPressed, isNotNull);
      expect(adapter.requestedPages, [1, 1, 1]);
    },
  );

  for (final checkedIn in [false, true]) {
    testWidgets(
      'successful action stays locked on failed and stale reads (checked in: $checkedIn)',
      (tester) async {
        adapter.checkedIn = checkedIn;
        await tester.pumpWidget(_app(const LearningAppointmentsPage()));
        await tester.pumpAndSettle();
        final l10n = AppLocalizations.of(
          tester.element(find.byType(LearningAppointmentsPage)),
        )!;
        final action = checkedIn
            ? l10n.learningSignOut
            : l10n.learningCancelAppointment;
        final status = checkedIn
            ? l10n.learningCompleted
            : l10n.learningCancelled;
        final button = find.widgetWithText(FilledButton, action);
        await tester.tap(button);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        adapter.failedAppointmentPage = 1;
        await tester.tap(
          find.descendant(of: find.byType(AlertDialog), matching: button),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(find.text(l10n.retry), findsOneWidget);
        expect(tester.widget<FilledButton>(button).onPressed, isNull);
        expect(
          find.descendant(
            of: find.byType(RefreshIndicator),
            matching: find.text(status),
          ),
          findsOneWidget,
        );

        adapter.failedAppointmentPage = null;
        await tester.tap(find.text(l10n.retry));
        await tester.pumpAndSettle();
        expect(find.text(l10n.retry), findsNothing);
        expect(tester.widget<FilledButton>(button).onPressed, isNull);
        adapter.appointmentStatus = checkedIn ? 4 : 3;
        await tester.tap(find.byTooltip(l10n.refresh));
        await tester.pumpAndSettle();
        expect(button, findsNothing);
        expect(adapter.requestedPages, [1, 1, 1, 1]);
        final actions = adapter.requests.where(
          (r) => !r.uri.path.endsWith('/queryMyAppoint'),
        );
        expect(
          actions.single.uri.path,
          endsWith(checkedIn ? '/signOut' : '/revocationAppointApp'),
        );
        expect(actions.single.data, {'id': '123'});
      },
    );

    testWidgets(
      'reservation dialog names the action and allows backing out (checked in: $checkedIn)',
      (tester) async {
        adapter.checkedIn = checkedIn;
        await tester.pumpWidget(
          _app(const LearningAppointmentsPage(), locale: const Locale('en')),
        );
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(LearningAppointmentsPage));
        final l10n = AppLocalizations.of(context)!;
        final action = checkedIn
            ? l10n.learningSignOut
            : l10n.learningCancelAppointment;
        await tester.tap(find.widgetWithText(FilledButton, action));
        // The progress bar behind the dialog runs until the action returns.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        final dialog = find.byType(AlertDialog);
        expect(
          find.widgetWithText(AlertDialog, l10n.learningSeatLabel('5', '797')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: dialog,
            matching: find.widgetWithText(FilledButton, action),
          ),
          findsOneWidget,
        );
        await tester.tap(
          find.widgetWithText(
            TextButton,
            MaterialLocalizations.of(context).backButtonTooltip,
          ),
        );
        await tester.pumpAndSettle();
        expect(dialog, findsNothing);
        expect(adapter.requests.single.uri.path, endsWith('/queryMyAppoint'));
      },
    );
  }

  testWidgets('retrying a failed third page retains both earlier pages', (
    tester,
  ) async {
    adapter.paginatedAppointments = true;
    adapter.failedAppointmentPage = 3;
    await tester.pumpWidget(_app(const LearningAppointmentsPage()));
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(
      tester.element(find.byType(LearningAppointmentsPage)),
    )!;
    final more = find.text(l10n.learningLoadMore);
    for (var page = 2; page <= 3; page++) {
      await tester.scrollUntilVisible(more, 450);
      await tester.pumpAndSettle();
      await tester.tap(more.hitTestable());
      await tester.pumpAndSettle();
    }
    expect(adapter.requestedPages, [1, 2, 3]);
    expect(more, findsNothing);
    final retry = find.text(l10n.retry);
    expect(retry, findsOneWidget);
    await tester.ensureVisible(retry);
    await tester.pumpAndSettle();
    adapter.failedAppointmentPage = null;
    await tester.tap(retry.hitTestable());
    await tester.pumpAndSettle();
    expect(adapter.requestedPages, [1, 2, 3, 3]);
    expect(retry, findsNothing);
    expect(more, findsNothing);
    await tester.scrollUntilVisible(find.textContaining('#1940'), 350);
    expect(find.textContaining('#1941'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('#1971'), -450);
    await tester.scrollUntilVisible(find.textContaining('#2000'), -450);
    expect(find.textContaining('#2000'), findsOneWidget);
  });

  testWidgets('failed reservations show one retry instead of an empty list', (
    tester,
  ) async {
    adapter.statusCode = 503;
    await tester.pumpWidget(_app(const LearningAppointmentsPage()));
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(
      tester.element(find.byType(LearningAppointmentsPage)),
    )!;
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text(l10n.learningNoAppointments), findsNothing);
    adapter.statusCode = 200;
    await tester.tap(find.text(l10n.retry));
    await tester.pumpAndSettle();
    expect(find.textContaining('#123'), findsOneWidget);
  });

  testWidgets('seat list retries a failed query on its own page', (
    tester,
  ) async {
    adapter.statusCode = 503;
    final date = learningDate(
      learningBeijingTime(DateTime.now()).add(const Duration(days: 1)),
    );
    await tester.pumpWidget(
      _app(
        LearningAvailableSeatsPage(
          date: date,
          begin: '08:00',
          end: '10:00',
          floor: '4',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('797'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    adapter.statusCode = 200;
    await tester.tap(find.byTooltip('刷新'));
    await tester.pumpAndSettle();
    expect(find.text('797'), findsOneWidget);
    expect(
      adapter.requests.where(
        (r) => r.uri.path.endsWith('/queryStationStatusByTime'),
      ),
      hasLength(2),
    );
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(400, 800), const Size(1200, 800)]) {
    testWidgets(
      'time cards select a range, limit duration and reset at $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(_app(const LearningSeatsPage()));
        await tester.pumpAndSettle();
        final tomorrow = learningDate(
          learningBeijingTime(DateTime.now()).add(const Duration(days: 1)),
        );
        await tester.tap(find.byTooltip(tomorrow));
        await tester.pumpAndSettle();
        InkWell card(String time) => tester.widget<InkWell>(
          find
              .ancestor(of: find.text(time), matching: find.byType(InkWell))
              .first,
        );
        await tester.tap(find.text('08:00'));
        await tester.pumpAndSettle();
        expect(card('12:00').onTap, isNotNull);
        expect(card('12:30').onTap, isNull);
        await tester.tap(find.text('09:00'));
        await tester.pumpAndSettle();
        final middle = tester.widget<Semantics>(
          find
              .ancestor(
                of: find.text('08:30'),
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget is Semantics && widget.properties.selected != null,
                ),
              )
              .first,
        );
        expect(middle.properties.selected, isTrue);
        await tester.ensureVisible(find.text('查询'));
        expect(
          tester
              .widget<FilledButton>(find.widgetWithText(FilledButton, '查询'))
              .onPressed,
          isNotNull,
        );
        await tester.ensureVisible(find.text('08:00'));
        await tester.tap(find.text('08:00'));
        await tester.pumpAndSettle();
        expect(card('12:30').onTap, isNotNull);
        await tester.ensureVisible(find.text('查询'));
        expect(
          tester
              .widget<FilledButton>(find.widgetWithText(FilledButton, '查询'))
              .onPressed,
          isNull,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  for (final size in [const Size(400, 800), const Size(1200, 1600)]) {
    testWidgets('debug buttons send raw parameters without dialogs at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _app(const LearningCenterDebugPage(), locale: const Locale('en')),
      );
      await tester.pumpAndSettle();
      final tokenField = tester
          .widgetList<TextField>(find.byType(TextField))
          .first;
      expect(tokenField.obscureText, isTrue);
      expect(find.byType(SwitchListTile), findsNothing);
      expect(find.textContaining('调试操作调用真实Learning center接口'), findsNothing);
      await tester.tap(find.byTooltip('Show token'));
      await tester.pumpAndSettle();
      expect(
        tester.widgetList<TextField>(find.byType(TextField)).first.obscureText,
        isFalse,
      );
      await tester.tap(find.byTooltip('Hide token'));
      await tester.pumpAndSettle();
      expect(
        tester.widgetList<TextField>(find.byType(TextField)).first.obscureText,
        isTrue,
      );
      await tester.tap(find.text('Appointments'));
      await tester.pumpAndSettle();
      final scroll = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      scroll.jumpTo(scroll.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(find.textContaining('"id": 123'), findsOneWidget);
      final idField = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.labelText == 'Appointment ID',
      );
      await tester.ensureVisible(idField);
      await tester.enterText(idField, '');
      adapter.statusCode = 401;
      await tester.ensureVisible(find.text('Direct check-in (debug)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Direct check-in (debug)'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      final signIn = adapter.requests.singleWhere(
        (r) => r.uri.path.endsWith('/signIn'),
      );
      expect(signIn.data, {'id': ''});
      scroll.jumpTo(scroll.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(find.textContaining('"statusCode": 401'), findsOneWidget);
      expect(await SsoService.instance.loadStudyToken(), 'fake-token');
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '');
      final dateField = find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == 'Date',
      );
      await tester.ensureVisible(dateField);
      await tester.enterText(dateField, 'bad-date');
      await tester.ensureVisible(find.text('Reserve seat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reserve seat'));
      await tester.pumpAndSettle();
      final reserve = adapter.requests.singleWhere(
        (r) => r.uri.path.endsWith('/addSpaceAppoint'),
      );
      expect(reserve.data, {
        'spaceId': '',
        'date': 'bad-date',
        'beginTime': '08:00',
        'endTime': '10:00',
      });
      expect(reserve.headers['token'], '');
      expect(
        adapter.requests.any(
          (r) => r.uri.path.endsWith('/queryStationStatusByTime'),
        ),
        isFalse,
      );
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [const Size(400, 800), const Size(1200, 800)]) {
    testWidgets('occupied seat opens time cards without an overlay at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      adapter.seatStatus = 1;
      final date = learningDate(
        learningBeijingTime(DateTime.now()).add(const Duration(days: 1)),
      );
      await tester.pumpWidget(
        _app(
          LearningAvailableSeatsPage(
            date: date,
            begin: '08:00',
            end: '10:00',
            floor: '5',
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(tester.element(find.text('797')))!;
      expect(
        tester.getSemantics(find.text('797')).label,
        '${l10n.learningSeatLabel('5', '797')} · ${l10n.learningOccupied}',
      );
      await tester.tap(find.text('797'));
      await tester.pumpAndSettle();
      expect(find.byType(LearningSeatTimesPage), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('08:00'), findsOneWidget);
      expect(find.text('08:30'), findsOneWidget);
      expect(find.text('空闲'), findsOneWidget);
      expect(find.text('已占用'), findsOneWidget);
      final request = adapter.requests.singleWhere(
        (r) => r.uri.path.endsWith('/querySpaceAppointTime'),
      );
      expect(request.data, {'spaceId': '1247', 'date': date});
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(LearningSeatTimesPage), findsNothing);
      expect(find.text('797'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('English learning center has localized entries', (tester) async {
    await tester.pumpWidget(
      _app(const LearningCenterPage(), locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Learning center'), findsOneWidget);
    expect(find.text('Reserve a seat'), findsOneWidget);
    expect(find.text('My reservations'), findsOneWidget);
    final l10n = AppLocalizations.of(
      tester.element(find.byType(LearningCenterPage)),
    )!;
    expect(find.text(l10n.learningReserveSubtitle), findsNothing);
    expect(find.text(l10n.learningInstructions), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
