import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as html;
import 'package:fzu_assistant/constants/injections/course_documents.dart';

void main() {
  test('course document rules only match their HTTPS page paths', () {
    final syllabus = RegExp(kTeachingProgramPattern);
    final plan = RegExp(kTeachingPlanPattern);

    for (final (pattern, path) in [
      (syllabus, '/pyfa/jxdg/TeachingProgram_view.aspx'),
      (plan, '/pyfa/skjh/TeachingPlan_view.aspx'),
    ]) {
      final base = 'https://jwcjwxt2.fzu.edu.cn:81$path';
      expect(pattern.hasMatch(base), isTrue);
      expect(pattern.hasMatch('$base?view=1'), isTrue);
      expect(pattern.hasMatch('$base#section'), isTrue);
      expect(pattern.hasMatch('http://jwcjwxt2.fzu.edu.cn:81$path'), isFalse);
      expect(
        pattern.hasMatch('https://jwcjwxt2.fzu.edu.cn.evil.test:81$path'),
        isFalse,
      );
      expect(pattern.hasMatch('$base.bak'), isFalse);
    }
    expect(
      syllabus.hasMatch(
        'https://jwcjwxt2.fzu.edu.cn:81/pyfa/skjh/TeachingPlan_view.aspx',
      ),
      isFalse,
    );
    expect(
      plan.hasMatch(
        'https://jwcjwxt2.fzu.edu.cn:81/pyfa/jxdg/TeachingProgram_view.aspx',
      ),
      isFalse,
    );
  });

  test('table cell selectors exclude nested and unrelated tables', () {
    final document = html.parse('''
      <table width="600px">
        <tr><td id="program-cell">
          <table><tr><td id="program-nested-cell">Details</td></tr></table>
        </td></tr>
      </table>
      <table width="800"><tr><td id="plan-cell">
        <table><tr><td id="plan-nested-cell">Details</td></tr></table>
      </td></tr></table>
      <table><tr><td id="unrelated-cell">Other</td></tr></table>
    ''');

    expect(
      document
          .querySelectorAll(
            '$kTeachingProgramMainTableSelector > tbody > tr > td',
          )
          .map((cell) => cell.id),
      ['program-cell'],
    );
    expect(
      document
          .querySelectorAll('$kTeachingPlanMainTableSelector > tbody > tr > td')
          .map((cell) => cell.id),
      ['plan-cell'],
    );
    expect(
      kTeachingProgramCss,
      contains('$kTeachingProgramMainTableSelector > tbody > tr > td'),
    );
    expect(
      kTeachingProgramCss,
      isNot(
        contains('$kTeachingProgramMainTableSelector table > tbody > tr > td'),
      ),
    );
    expect(
      kTeachingPlanCss,
      contains('$kTeachingPlanMainTableSelector > tbody > tr > td'),
    );
  });

  test('CSS applies only to narrow touch screens and leaves print alone', () {
    for (final css in [kTeachingProgramCss, kTeachingPlanCss]) {
      expect(
        css,
        contains('@media screen and (max-width: 600px) and (pointer: coarse)'),
      );
    }
    expect(kTeachingProgramCss, contains('width: 100% !important'));
    expect(kTeachingPlanCss, contains('width: 800px !important'));
    expect(kTeachingPlanCss, contains('overflow-x: auto'));
    expect(kCourseDocumentViewportJs, contains('meta[name="viewport"]'));
  });
}
