import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/mark.dart';
import 'package:fzu_assistant/model/semester_summary.dart';
import 'package:fzu_assistant/screen/toolbox/marks/marks_page.dart';

void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('学期汇总仅在有估算值时说明 GPA 加权方式 ($locale)', (tester) async {
      final l10n = lookupAppLocalizations(locale);
      Future<void> showSummary(String gpa) async {
        final mark = Mark(
          type: '',
          semester: '202601',
          name: '数学',
          credits: '3',
          score: '85',
          gpa: gpa,
          earnedCredits: '3',
          electiveType: '必修',
          examType: '',
          teacher: '',
          classroom: '',
          examTime: '',
        );
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SemesterSummaryCard(
                summary: SemesterSummary.fromMarks([mark]),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.gradesSummaryRules), findsOneWidget);
      }

      await showSummary('3.5');
      expect(find.text(l10n.gradesSummaryGpaNote), findsOneWidget);
      expect(find.text(l10n.gradesSummaryIncompleteGpa), findsNothing);

      await showSummary('');
      expect(find.text(l10n.gradesSummaryGpaNote), findsNothing);
      expect(find.text(l10n.gradesSummaryIncompleteGpa), findsOneWidget);
      expect(find.text(l10n.gradesSummaryMissingValue), findsOneWidget);
    });
  }
}
