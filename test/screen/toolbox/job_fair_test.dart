import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/job_fair.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/toolbox/job_fair/job_fair_page.dart';
import 'package:fzu_assistant/service/api/job_fair_service.dart';

JobFairMonthData _events(JobFairMonth month, {String? title}) =>
    JobFairMonthData(
      month: month,
      events: [
        JobFair(
          id: 'event-${month.apiValue}',
          title: title ?? '活动 ${month.apiValue}',
          place: '旗山校区',
          startsAt: DateTime.utc(month.year, month.month, 6, 6, 30),
          type: JobFairType.careerTalk,
        ),
      ],
    );

class _Service extends JobFairService {
  final requests = <JobFairMonth>[];
  final replies = <Future<JobFairMonthData> Function(JobFairMonth)>[];

  @override
  Future<JobFairMonthData> getMonth(JobFairMonth month) {
    requests.add(month);
    return replies.isEmpty
        ? Future.value(_events(month))
        : replies.removeAt(0)(month);
  }
}

DateTime _now() => DateTime.utc(2026, 11, 5, 2);

Widget _app(
  JobFairService service, {
  Locale locale = const Locale('zh'),
  WidgetBuilder? details,
  TextScaler? textScaler,
}) => MaterialApp(
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: textScaler == null
      ? null
      : (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: child!,
        ),
  routes: {
    AppRoutes.webview: details ?? (_) => const Scaffold(body: Text('details')),
  },
  home: JobFairPage(service: service, now: _now),
);

void main() {
  final zh = lookupAppLocalizations(const Locale('zh'));
  final en = lookupAppLocalizations(const Locale('en'));
  late _Service service;
  setUp(() => service = _Service());
  tearDown(() => service.close());

  testWidgets(
    'shows Beijing event time and opens details with no cookie injection',
    (tester) async {
      WebViewArgs? arguments;
      await tester.pumpWidget(
        _app(
          service,
          details: (context) {
            arguments =
                ModalRoute.of(context)!.settings.arguments! as WebViewArgs;
            return const Scaffold(body: Text('details'));
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('招聘会／宣讲会'), findsOneWidget);
      expect(find.text('14:30 · 宣讲会\n旗山校区'), findsOneWidget);
      expect(find.text(zh.jobFairUpcoming), findsOneWidget);
      expect(find.text(zh.jobFairDescription), findsOneWidget);
      await tester.tap(find.text('活动 2026/11'));
      await tester.pumpAndSettle();
      expect(arguments, isNotNull);
      expect(arguments!.injectCookies, isFalse);
      expect(arguments!.injectSsoCookies, isFalse);
      final uri = Uri.parse(arguments!.url);
      expect(JobFair.isOfficialDetailUri(uri), isTrue);
      expect(uri.queryParameters['id'], 'event-2026/11');
    },
  );

  testWidgets('refresh keeps existing events while loading and after failure', (
    tester,
  ) async {
    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();
    final pending = Completer<JobFairMonthData>();
    service.replies.add((_) => pending.future);
    await tester.tap(find.byTooltip('刷新'));
    await tester.pump();
    expect(find.text('活动 2026/11'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    pending.completeError(const JobFairException(JobFairFailure.network));
    await tester.pumpAndSettle();
    expect(find.text('活动 2026/11'), findsOneWidget);
    expect(find.text(zh.jobFairRefreshFailed), findsOneWidget);
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text(zh.jobFairRefreshFailed), findsNothing);
    expect(service.requests, hasLength(3));
  });

  testWidgets(
    'first-load errors offer retry without pretending the month is empty',
    (tester) async {
      service.replies.add(
        (_) => Future.error(const JobFairException(JobFairFailure.response)),
      );
      await tester.pumpWidget(_app(service));
      await tester.pumpAndSettle();
      expect(find.text(zh.jobFairLoadFailed), findsOneWidget);
      expect(find.text(zh.jobFairNoEvents), findsNothing);
      await tester.tap(find.text('重试'));
      await tester.pumpAndSettle();
      expect(find.text('活动 2026/11'), findsOneWidget);
    },
  );

  testWidgets('only the latest requested month can replace the list', (
    tester,
  ) async {
    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();
    final december = Completer<JobFairMonthData>();
    final january = Completer<JobFairMonthData>();
    service.replies.addAll([(_) => december.future, (_) => january.future]);
    await tester.tap(find.byTooltip('下个月'));
    await tester.pump();
    await tester.tap(find.byTooltip('下个月'));
    await tester.pump();
    january.complete(_events(JobFairMonth(2027, 1)));
    await tester.pumpAndSettle();
    december.complete(_events(JobFairMonth(2026, 12)));
    await tester.pumpAndSettle();
    expect(find.text('活动 2027/01'), findsOneWidget);
    expect(find.text('活动 2026/12'), findsNothing);
    await tester.tap(find.byTooltip('回到本月'));
    await tester.pumpAndSettle();
    expect(find.text('活动 2026/11'), findsOneWidget);
    expect(service.requests.last, JobFairMonth(2026, 11));
  });

  testWidgets('failed month navigation labels the retained month explicitly', (
    tester,
  ) async {
    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();
    service.replies.add(
      (_) => Future.error(const JobFairException(JobFairFailure.network)),
    );
    await tester.tap(find.byTooltip('下个月'));
    await tester.pumpAndSettle();
    expect(find.text('活动 2026/11'), findsOneWidget);
    expect(find.text(zh.jobFairShowingPreviousMonth), findsOneWidget);
    expect(find.text('2026年11月'), findsOneWidget);
    expect(find.text('2026年12月'), findsOneWidget);
  });

  testWidgets(
    'long event details remain readable and tappable on a narrow phone',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const title =
          '2026 Graduate Recruitment Fair: Renewable Energy and Advanced Manufacturing';
      const place = 'Qishan Campus, Main Teaching Building, Conference Hall';
      service.replies.add(
        (month) => Future.value(
          JobFairMonthData(
            month: month,
            events: [
              JobFair(
                id: 'long-event',
                title: title,
                place: place,
                startsAt: DateTime.utc(2026, 11, 11, 6, 30),
                type: JobFairType.recruitment,
              ),
            ],
          ),
        ),
      );
      await tester.pumpWidget(
        _app(
          service,
          locale: const Locale('en'),
          textScaler: const TextScaler.linear(1.4),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      expect(find.text('14:30 · Job fair\n$place'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text(title));
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(find.text('details'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'month picker and empty state work in English on a narrow screen',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      service.replies.add(
        (month) => Future.value(JobFairMonthData(month: month, events: [])),
      );
      await tester.pumpWidget(_app(service, locale: const Locale('en')));
      await tester.pumpAndSettle();
      expect(find.text(en.jobFairNoEvents), findsOneWidget);
      expect(find.text(en.jobFairDescription), findsNothing);
      await tester.tap(find.text('November 2026'));
      await tester.pumpAndSettle();
      expect(find.text('Select month'), findsOneWidget);
      await tester.tap(find.text('Dec'));
      await tester.pumpAndSettle();
      expect(service.requests.last, JobFairMonth(2026, 12));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'late responses after leaving the page do not update disposed hooks',
    (tester) async {
      final pending = Completer<JobFairMonthData>();
      service.replies.add((_) => pending.future);
      await tester.pumpWidget(_app(service));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      pending.complete(_events(JobFairMonth(2026, 11)));
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
