import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart';
import 'package:fzu_assistant/service/api/academic_service.dart';

void main() {
  test('fallback pairs a major only with the link in its own result row', () {
    final doc = parse('''
      <table><tr><td><table>
        <tr><td>（工学）计算机技术</td>
          <td><a href="pyfa_bzy.aspx?nj=2023&amp;zyh=CS01">查看</a></td></tr>
        <tr><td>（工学）计算机科学与技术</td>
          <td><a href="pyfa_bzy.aspx?nj=2023&amp;zyh=CS02">查看</a></td></tr>
      </table></td></tr></table>
    ''');
    final url = AcademicService.parseCultivatePlanLink(doc, '计算机科学与技术');
    expect(Uri.parse(url).queryParameters['zyh'], 'CS02');
  });

  test(
    'fallback rejects other pages in the same teaching-office directory',
    () {
      final doc = parse('''
      <table><tr><td>（工学）计算机科学与技术</td>
        <td><a href="pyfa_wrong.aspx?nj=2023&amp;zyh=CS01">查看</a></td>
      </tr></table>
    ''');
      expect(
        () => AcademicService.parseCultivatePlanLink(doc, '计算机科学与技术'),
        throwsException,
      );
    },
  );

  test('fallback skips the same major in a different grade or college', () {
    final doc = parse('''
      <table>
        <tr><td>软件工程</td>
          <td><a href="pyfa_bzy.aspx?nj=2024&amp;xyh=CS&amp;zyh=01">查看</a></td></tr>
        <tr><td>软件工程</td>
          <td><a href="pyfa_bzy.aspx?nj=2023&amp;xyh=OTHER&amp;zyh=02">查看</a></td></tr>
        <tr><td>软件工程</td>
          <td><a href="pyfa_bzy.aspx?nj=2023&amp;xyh=CS&amp;zyh=03">查看</a></td></tr>
      </table>
    ''');
    final url = AcademicService.parseCultivatePlanLink(
      doc,
      '软件工程',
      grade: '2023',
      college: 'CS',
    );
    expect(Uri.parse(url).queryParameters['zyh'], '03');
  });

  test('fallback matches exact major and only accepts official plan links', () {
    final doc = parse(
      '''<table><tr><td>（工学）计算机科学与技术</td>
      <td><a href="javascript:pop1('pyfa_bzy.aspx?nj=2023&amp;zyh=10')">查看</a></td></tr>
      <tr><td>计算机</td><td><a href="pyfa_wrong.aspx">查看</a></td></tr></table>''',
    );
    expect(
      AcademicService.parseCultivatePlanLink(doc, '计算机科学与技术'),
      'https://jwcjwxt2.fzu.edu.cn:81/pyfa/pyjh/pyfa_bzy.aspx?nj=2023&zyh=10',
    );
    expect(
      () => AcademicService.parseCultivatePlanLink(doc, '软件工程'),
      throwsException,
    );
    expect(
      () => AcademicService.parseCultivatePlanLink(
        parse('<tr><td>软件工程</td></tr>'),
        '',
      ),
      throwsException,
    );
    final malicious = parse(
      '<table><tr><td>软件工程</td><td><a href="https://example.com/pyfa/x">x</a></td></tr></table>',
    );
    expect(
      () => AcademicService.parseCultivatePlanLink(malicious, '软件工程'),
      throwsException,
    );
  });
}
