import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/evaluation.dart';
import 'package:fzu_assistant/screen/toolbox/evaluation/evaluation_captcha_dialog.dart';
import 'package:fzu_assistant/screen/toolbox/evaluation/evaluation_page.dart';
import 'package:fzu_assistant/screen/toolbox/evaluation/widgets/evaluation_teacher_card.dart';
import 'package:fzu_assistant/service/api/academic_service.dart';

const _items = [
  EvaluationSubmitItem(
    teacher: EvaluationTeacher(
      courseName: 'Course A',
      teacherName: 'Teacher A',
      params: {'teacher': 'a'},
    ),
    score: '90',
    comment: 'Comment A',
  ),
  EvaluationSubmitItem(
    teacher: EvaluationTeacher(
      courseName: 'Course B',
      teacherName: 'Teacher B',
      params: {'teacher': 'b'},
    ),
    score: '95',
    comment: 'Comment B',
  ),
];

Uint8List _captchaImage() =>
    File('test/fixtures/captcha/c1.gif').readAsBytesSync();

class _EvaluationService extends AcademicService {
  final submissions = <Completer<bool>>[];
  final submittedTeachers = <String>[];
  final retryCaptcha = Completer<Uint8List>();
  final textbook = (courseName: 'Materials', form: Uri.parse('?kcdm=A1'));
  final submittedBooks = <TextbookFeedback>[];
  bool bookAccepted = false;
  List<EvaluationTeacher> teachers = [];
  int reads = 0;
  bool failRead = false;
  bool failFirstCaptcha = false;
  int captchaRequests = 0;

  @override
  Future<PendingEvaluations> getPendingEvaluations(String type) async {
    reads++;
    if (failRead) throw StateError('Offline');
    return (
      teachers: type == 'xqxk' ? teachers : <EvaluationTeacher>[],
      textbooks: <TextbookEvaluation>[
        if (type == 'score' && !bookAccepted) textbook,
      ],
    );
  }

  @override
  Future<bool> submitTextbookEvaluation(
    TextbookEvaluation textbook,
    TextbookFeedback feedback,
    String captcha,
  ) async {
    submittedBooks.add(feedback);
    bookAccepted = true;
    return true;
  }

  @override
  Future<Uint8List> getEvaluationCaptcha() async {
    captchaRequests++;
    if (captchaRequests == 1 && failFirstCaptcha) throw StateError('Offline');
    if (captchaRequests == 2) return retryCaptcha.future;
    return _captchaImage();
  }

  @override
  Future<bool> submitEvaluation(
    Map<String, String> teacherParams,
    String score,
    String comment,
    String captcha,
  ) {
    submittedTeachers.add(teacherParams['teacher']!);
    final submission = Completer<bool>();
    submissions.add(submission);
    return submission.future;
  }
}

Future<void> _openDialog(
  WidgetTester tester,
  _EvaluationService service, {
  bool landscape = false,
  VoidCallback? onSuccess,
  bool enterCode = true,
  List<EvaluationSubmitItem> items = _items,
}) async {
  tester.view.physicalSize = landscape
      ? const Size(960, 540)
      : const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showEvaluationCaptchaDialog(
              context,
              service,
              items,
              onSuccess ?? () {},
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
  if (enterCode) await tester.enterText(find.byType(TextField), '1234');
}

EvaluationTeacher _teacher(String id, {bool renewed = false}) =>
    EvaluationTeacher(
      courseName: 'Course',
      teacherName: 'Teacher',
      params: renewed
          ? {'id': 'new', 'teacher': id, 'term': '1'}
          : {'term': '1', 'teacher': id, 'id': 'old'},
    );

Future<void> _openPage(WidgetTester tester, _EvaluationService service) async {
  tester.view.physicalSize = const Size(520, 1450);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: EvaluationPage(service: service),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _card(String id) => find.byWidgetPredicate(
  (widget) =>
      widget is EvaluationTeacherCard && widget.teacher.params['teacher'] == id,
);

Finder _cardField(String id) =>
    find.descendant(of: _card(id), matching: find.byType(TextField));

Future<void> _submitFirst(WidgetTester tester) async {
  await tester.tap(
    find.descendant(of: _card('a'), matching: find.byType(FilledButton)),
  );
  await tester.pumpAndSettle();
  final captcha = find.byWidgetPredicate(
    (widget) => widget is TextField && widget.autofocus,
  );
  await tester.enterText(captcha, '1234');
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pump();
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  testWidgets(
    'preserve teacher drafts by form across refresh, reorder and single submission',
    (tester) async {
      final service = _EvaluationService()
        ..teachers = [_teacher('a'), _teacher('b')];
      await _openPage(tester, service);
      final a = tester.widget<EvaluationTeacherCard>(_card('a'));
      final b = tester.widget<EvaluationTeacherCard>(_card('b'));
      a.onScoreChanged('90');
      a.onCommentChanged(1);
      b.onScoreChanged('88');
      b.onCommentChanged(defaultComments.length);
      b.onCustomCommentChanged('Detailed feedback');
      await tester.pumpAndSettle();

      service.teachers = [
        _teacher('b', renewed: true),
        _teacher('a', renewed: true),
      ];
      await tester
          .widget<RefreshIndicator>(find.byType(RefreshIndicator).first)
          .onRefresh();
      await tester.pumpAndSettle();
      expect(
        tester.widget<EvaluationTeacherCard>(_card('a')).selectedComment,
        1,
      );
      expect(tester.widget<TextField>(_cardField('a')).controller!.text, '90');
      expect(
        tester.widget<TextField>(_cardField('b').first).controller!.text,
        '88',
      );
      expect(find.text('Detailed feedback'), findsOneWidget);

      await _submitFirst(tester);
      expect(service.submittedTeachers, ['a']);
      service.teachers = [_teacher('b'), _teacher('c')];
      service.submissions.single.complete(true);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(_card('a'), findsNothing);
      expect(
        tester.widget<TextField>(_cardField('b').first).controller!.text,
        '88',
      );
      expect(find.text('Detailed feedback'), findsOneWidget);
      expect(tester.widget<EvaluationTeacherCard>(_card('c')).score, isEmpty);
      expect(
        tester.widget<EvaluationTeacherCard>(_card('c')).selectedComment,
        isNull,
      );
    },
  );

  testWidgets(
    'late success removes accepted form even when the host refresh fails',
    (tester) async {
      final service = _EvaluationService()
        ..teachers = [_teacher('a'), _teacher('b')];
      await _openPage(tester, service);
      await tester.tap(find.byIcon(Icons.done_all));
      await tester.pumpAndSettle();
      await _submitFirst(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      final before = service.reads;
      expect(
        tester
            .widget<FilledButton>(
              find.descendant(
                of: _card('a'),
                matching: find.byType(FilledButton),
              ),
            )
            .onPressed,
        isNull,
      );
      service.failRead = true;
      service.submissions.single.complete(true);
      await tester.pumpAndSettle();
      expect(service.reads, before + 1);
      expect(_card('a'), findsNothing);
      expect(find.text(en.retry), findsOneWidget);
      expect(tester.widget<EvaluationTeacherCard>(_card('b')).score, '100');
      expect(service.submittedTeachers, ['a']);
    },
  );

  testWidgets(
    'empty and zero scores differ and the score field names the teacher',
    (tester) async {
      final service = _EvaluationService()..teachers = [_teacher('a')];
      await _openPage(tester, service);
      final field = _cardField('a');
      final submit = find.descendant(
        of: _card('a'),
        matching: find.byType(FilledButton),
      );
      await tester.tap(find.text(defaultComments.first));
      await tester.pumpAndSettle();
      final controller = tester.widget<TextField>(field).controller!;
      expect(controller.text, isEmpty);
      expect(tester.getSemantics(field).label, contains('Teacher'));
      expect(tester.getSemantics(field).label, contains(en.evalScoreHint));
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      await tester.enterText(field, '0');
      await tester.pump();
      expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
      expect(tester.widget<EvaluationTeacherCard>(_card('a')).score, '0');
      await tester.enterText(field, '120');
      await tester.pump();
      expect(controller.text, '100');
      await tester.enterText(field, '');
      await tester.pump();
      expect(controller.text, isEmpty);
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    },
  );

  testWidgets(
    'textbook draft survives collapse and tab changes, then submits from Grades',
    (tester) async {
      final service = _EvaluationService()..teachers = [_teacher('a')];
      tester.view.physicalSize = const Size(450, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: EvaluationPage(service: service),
        ),
      );
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(
        tester.element(find.byType(EvaluationPage)),
      )!;
      final fill = find.widgetWithIcon(IconButton, Icons.done_all);
      expect(tester.widget<IconButton>(fill).onPressed, isNotNull);
      await tester.tap(fill);
      await tester.pumpAndSettle();
      expect(find.text('100'), findsOneWidget);
      await tester.tap(find.text(l10n.evalTabScore));
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(fill).onPressed, isNull);
      await tester.tap(find.text('Materials'));
      await tester.pumpAndSettle();
      final submit = find.widgetWithText(FilledButton, 'Submit');
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      final dropdowns = find.byType(DropdownButton<TextbookRating>);
      for (var index = 0; index < TextbookDimension.values.length; index++) {
        await tester.tap(dropdowns.at(index));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Satisfied').hitTestable().last);
        await tester.pumpAndSettle();
      }
      await tester.enterText(find.byType(TextFormField), 'More examples');
      await tester.tap(find.text('Materials'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.evalTabXqxk));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.evalTabScore));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Materials'));
      await tester.pumpAndSettle();
      expect(find.text('More examples'), findsOneWidget);
      expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Refresh captcha'), findsOneWidget);
      expect(service.submittedBooks, isEmpty);
      final captcha = find.byWidgetPredicate(
        (widget) => widget is TextField && widget.autofocus,
      );
      await tester.enterText(captcha, '1234');
      expect(
        tester.widget<TextField>(captcha).decoration!.labelText,
        l10n.captcha,
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text(l10n.evalSuccess), findsOneWidget);
      expect(find.text(l10n.captcha), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(service.submittedBooks.single.suggestion, 'More examples');
      expect(
        service.submittedBooks.single.ratings.values,
        everyElement(TextbookRating.satisfied),
      );
      expect(find.text('Materials'), findsNothing);
      expect(find.text(l10n.noEvaluationData), findsOneWidget);
      expect(find.text(l10n.evalSuccess), findsNothing);
    },
  );

  testWidgets('retrying a mixed batch skips an accepted textbook', (
    tester,
  ) async {
    final service = _EvaluationService();
    await _openDialog(
      tester,
      service,
      items: [
        TextbookSubmitItem(service.textbook, const TextbookFeedback()),
        _items.first,
      ],
    );
    tester.widget<FilledButton>(find.byType(FilledButton)).onPressed!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    service.submissions.single.complete(false);
    await tester.pump();
    service.retryCaptcha.complete(_captchaImage());
    await tester.pump();
    await tester.enterText(find.byType(TextField), '5678');
    tester.widget<FilledButton>(find.byType(FilledButton)).onPressed!();
    await tester.pump();
    expect(service.submittedBooks, hasLength(1));
    expect(service.submittedTeachers, ['a', 'a']);
    service.submissions.last.complete(true);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  });

  testWidgets(
    'changing captcha clears the input and blocks queued refresh and submit',
    (tester) async {
      final service = _EvaluationService();
      await _openDialog(tester, service);
      final input = find.byType(TextField);
      final button = find.byType(FilledButton);
      final refresh = tester
          .widget<TextButton>(
            find.widgetWithText(TextButton, 'Refresh captcha'),
          )
          .onPressed!;
      final submit = tester.widget<FilledButton>(button).onPressed!;
      refresh();
      refresh();
      submit();
      await tester.pump();
      expect(service.captchaRequests, 2);
      expect(service.submittedTeachers, isEmpty);
      expect(find.byType(Image), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      service.retryCaptcha.complete(_captchaImage());
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsOneWidget);
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      await tester.tap(button);
      await tester.pump();
      expect(service.submittedTeachers, isEmpty);
      expect(find.text(en.evalCaptchaRequired), findsOneWidget);
    },
  );

  for (final firstLoad in [true, false]) {
    testWidgets(
      'captcha failure clears stale image and supports retry (initial: $firstLoad)',
      (tester) async {
        final service = _EvaluationService()..failFirstCaptcha = firstLoad;
        await _openDialog(tester, service, enterCode: !firstLoad);
        final refresh = find.text('Refresh captcha');
        if (!firstLoad) {
          await tester.tap(find.byType(Image));
          await tester.pump();
          service.retryCaptcha.completeError(StateError('Offline'));
          await tester.pumpAndSettle();
        }
        expect(find.byType(Image), findsNothing);
        expect(find.text(en.captchaFetchFailed(en.captcha)), findsOneWidget);
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          isEmpty,
        );
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull,
        );
        await tester.tap(refresh);
        if (firstLoad) service.retryCaptcha.complete(_captchaImage());
        await tester.pumpAndSettle();
        expect(find.text(en.captchaFetchFailed(en.captcha)), findsNothing);
        expect(find.byType(Image), findsOneWidget);
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNotNull,
        );
        expect(service.submittedTeachers, isEmpty);
      },
    );
  }

  testWidgets(
    'immediate captcha rejection clears the visible input before a retry',
    (tester) async {
      final service = _EvaluationService();
      await _openDialog(tester, service);
      final input = tester.widget<TextField>(find.byType(TextField));
      input.onSubmitted!('1234');
      service.submissions.single.complete(false);
      service.retryCaptcha.complete(_captchaImage());
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
    },
  );

  testWidgets('queued input and button callbacks submit only once', (
    tester,
  ) async {
    final service = _EvaluationService();
    await _openDialog(tester, service);
    final submit = tester
        .widget<FilledButton>(find.byType(FilledButton))
        .onPressed!;
    final onSubmitted = tester
        .widget<TextField>(find.byType(TextField))
        .onSubmitted!;

    submit();
    onSubmitted('1234');
    submit();
    await tester.pump();

    expect(service.submittedTeachers, ['a']);
    service.submissions.single.complete(false);
    await tester.pump();
    service.retryCaptcha.completeError(StateError('Captcha unavailable'));
    await tester.pump();
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'rejected submission keeps a valid item while captcha refreshes',
    (tester) async {
      final service = _EvaluationService();
      await _openDialog(tester, service);
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed!();
      await tester.pump();
      service.submissions.single.complete(false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(service.captchaRequests, 2);
      expect(find.text('Teacher A'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(tester.takeException(), isNull);

      service.retryCaptcha.completeError(StateError('Captcha unavailable'));
      await tester.pump();
      expect(find.byType(TextField), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      expect(find.text(en.captchaFetchFailed(en.captcha)), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'closing during submission stops the batch and reports late success once',
    (tester) async {
      final service = _EvaluationService();
      var successes = 0;
      await _openDialog(
        tester,
        service,
        landscape: true,
        onSuccess: () => successes++,
      );
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed!();
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      service.submissions.single.complete(true);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(service.submittedTeachers, ['a']);
      expect(successes, 1);
      expect(find.text('Open'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('closing during captcha refresh ignores its late result', (
    tester,
  ) async {
    final service = _EvaluationService();
    await _openDialog(tester, service, landscape: true);
    tester.widget<FilledButton>(find.byType(FilledButton)).onPressed!();
    await tester.pump();
    service.submissions.single.complete(false);
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    service.retryCaptcha.completeError(StateError('Captcha unavailable'));
    await tester.pump();

    expect(service.submittedTeachers, ['a']);
    expect(find.text('Open'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'closing during a second request waits for its result and refreshes once',
    (tester) async {
      final service = _EvaluationService();
      var refreshes = 0;
      await _openDialog(tester, service, onSuccess: () => refreshes++);
      await tester.tap(find.byType(FilledButton));
      await tester.pump();
      service.submissions.first.complete(true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(service.submittedTeachers, ['a', 'b']);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(refreshes, 0);
      service.submissions.last.complete(true);
      await tester.pumpAndSettle();
      expect(refreshes, 1);
    },
  );

  testWidgets(
    'late submission failure after dismissal does not report success',
    (tester) async {
      final service = _EvaluationService();
      var refreshes = 0;
      await _openDialog(tester, service, onSuccess: () => refreshes++);
      await tester.tap(find.byType(FilledButton));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      service.submissions.single.completeError(StateError('Offline'));
      await tester.pumpAndSettle();
      expect(refreshes, 0);
      expect(service.submittedTeachers, ['a']);
      expect(tester.takeException(), isNull);
    },
  );
}
