import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/constants/injections/academic_portal.dart';
import 'package:html/parser.dart' as html;

void main() {
  String portal(String path) => 'https://jwcjwxt2.fzu.edu.cn:81$path';
  final forms = RegExp(kAcademicPortalFormsPattern);
  final emptyRoom = RegExp(kAcademicPortalEmptyRoomPattern);

  test('forms pattern covers only the known selection and application pages', () {
    for (final path in [
      '/student/glxk/xqxk/xqxk_cszt.aspx',
      '/student/glxk/xxk/xxk_cszt.aspx',
      '/student/glxk/cxxk/cxxk_cszt.aspx',
      '/student/glxk/erzyxk/erzyxk_cszt.aspx',
      '/student/glsq/zzysq/zzyapplication.aspx',
      '/student/glsq/hksq/hkapplication.aspx',
      '/student/glsq/mxsq/mxapplication.aspx',
      '/student/glsq/fxsq/fxapplication.aspx',
      '/student/glsq/jssq/classroomapplication.aspx',
      '/student/glsq/xftd/xftd_cszt.aspx',
      '/student/glsq/majordistribution/major_cszt.aspx',
      '/student/glsq/xxzcy/xxzcy_cszt.aspx',
    ]) {
      expect(forms.hasMatch(portal(path)), isTrue, reason: path);
      expect(forms.hasMatch(portal('$path?id=SESSION')), isTrue, reason: path);
      expect(forms.hasMatch(portal('$path#result')), isTrue, reason: path);
    }

    for (final url in [
      'http://jwcjwxt2.fzu.edu.cn:81/student/glsq/hksq/hkapplication.aspx',
      'https://jwcjwxt2.fzu.edu.cn:82/student/glsq/hksq/hkapplication.aspx',
      'https://jwcjwxt2.fzu.edu.cn.evil.test:81/student/glsq/hksq/hkapplication.aspx',
      'https://another.fzu.edu.cn/student/glsq/hksq/hkapplication.aspx',
      'https://jwcjwxt2.fzu.edu.cn:81/student/glsq/hksq/hkapplication.aspx.bak',
      'https://jwcjwxt2.fzu.edu.cn:81/student/glsq/hksq/other.aspx',
      'https://jwcjwxt2.fzu.edu.cn:81/student/glsq/hksq/hkapplication.aspx/extra',
      'https://jwcjwxt2.fzu.edu.cn:81/student/glxk/xqxk/other.aspx',
      'https://jwcjwxt2.fzu.edu.cn:81/student/glxk/xqxk/xqxk_cszt.aspx.bak',
      'https://jwcjwxt2.fzu.edu.cn:81/kkgl/kbcx/kbcx_kjs.aspx',
    ]) {
      expect(forms.hasMatch(url), isFalse, reason: url);
    }
  });

  test('empty-room rule is limited to the official kbcx_kjs page', () {
    expect(emptyRoom.hasMatch(portal('/kkgl/kbcx/kbcx_kjs.aspx')), isTrue);
    expect(
      emptyRoom.hasMatch(portal('/kkgl/kbcx/kbcx_kjs.aspx?id=SESSION')),
      isTrue,
    );
    expect(
      emptyRoom.hasMatch(portal('/kkgl/kbcx/kbcx_kjs.aspx#result')),
      isTrue,
    );

    for (final url in [
      'http://jwcjwxt2.fzu.edu.cn:81/kkgl/kbcx/kbcx_kjs.aspx',
      'https://jwcjwxt2.fzu.edu.cn:82/kkgl/kbcx/kbcx_kjs.aspx',
      'https://jwcjwxt2.fzu.edu.cn.evil.test:81/kkgl/kbcx/kbcx_kjs.aspx',
      'https://jwcjwxt2.fzu.edu.cn:81/kkgl/kbcx/kbcx_kjs.aspx.bak',
      'https://jwcjwxt2.fzu.edu.cn:81/kkgl/kbcx/kbcx_kjs.aspx/extra',
      'https://jwcjwxt2.fzu.edu.cn:81/kkgl/kbcx/other.aspx',
    ]) {
      expect(emptyRoom.hasMatch(url), isFalse, reason: url);
    }
  });

  test(
    'CSS is mobile-only and keeps wide result tables independently scrollable',
    () {
      for (final css in [
        kAcademicPortalFormsCss,
        kAcademicPortalEmptyRoomCss,
      ]) {
        expect(css, contains('@media screen and (max-width: 600px)'));
        expect(css, contains('screen and (max-device-width: 600px)'));
      }

      expect(
        kAcademicPortalFormsCss,
        contains('[data-fzu-academic-table-scroll]'),
      );
      expect(kAcademicPortalFormsCss, contains('overflow-x: auto'));
      expect(
        kAcademicPortalFormsCss,
        contains('-webkit-overflow-scrolling: touch'),
      );
      expect(kAcademicPortalFormsCss, contains('contain: inline-size'));
      expect(
        kAcademicPortalFormsCss,
        contains('[data-fzu-academic-table-cell]'),
      );
      expect(kAcademicPortalFormsCss, contains('[data-fzu-academic-filter]'));
      expect(kAcademicPortalFormsCss, contains('width: max-content'));
      expect(kAcademicPortalFormsCss, contains('min-width: 100%'));
      expect(kAcademicPortalFormsCss, contains('min-height: 44px'));
      expect(kAcademicPortalFormsCss, contains('form#form1 textarea'));
      expect(kAcademicPortalEmptyRoomCss, contains('form#form1'));
      expect(kAcademicPortalEmptyRoomCss, contains('#jslxdpl'));
      expect(kAcademicPortalEmptyRoomCss, contains('#jsdpl'));
    },
  );

  test(
    'wrapper JS is scoped, idempotent, and never submits or rewrites forms',
    () {
      expect(kAcademicPortalFormsJs, contains('matchMedia'));
      expect(kAcademicPortalFormsJs, contains('max-width: 600px'));
      expect(
        kAcademicPortalFormsJs,
        contains(kAcademicPortalDataTableSelector),
      );
      expect(
        kAcademicPortalFormsJs,
        contains('data-fzu-academic-table-scroll'),
      );
      expect(kAcademicPortalFormsJs, contains('closest'));
      expect(kAcademicPortalFormsJs, contains('insertBefore'));
      expect(kAcademicPortalFormsJs, contains('data-fzu-academic-table-cell'));
      expect(kAcademicPortalFormsJs, contains('data-fzu-academic-filter'));
      expect(kAcademicPortalFormsJs, isNot(contains('table[width=')));
      expect(kAcademicPortalFormsJs, isNot(contains('.submit(')));
      expect(kAcademicPortalFormsJs, isNot(contains('requestSubmit')));
      expect(kAcademicPortalFormsJs, isNot(contains('.action')));
      expect(kAcademicPortalFormsJs, isNot(contains('value =')));
    },
  );

  test('DataList selector leaves header and layout tables alone', () {
    final document = html.parse('''
      <form id="form1">
        <table id="table2" width="100%"><tr><td>Header</td></tr></table>
        <table id="ContentPlaceHolder1_DataList_xxk" width="90%">
          <tr><td>Rows</td></tr>
        </table>
        <table id="ContentPlaceHolder1_DataList_mt" width="90%">
          <tr><td>Rows</td></tr>
        </table>
        <table id="layout" width="100%"><tr><td>Layout</td></tr></table>
      </form>
    ''');

    expect(
      document
          .querySelectorAll(kAcademicPortalDataTableSelector)
          .map((element) => element.id),
      ['ContentPlaceHolder1_DataList_xxk', 'ContentPlaceHolder1_DataList_mt'],
    );
  });

  group('sanitized offline response fixtures', () {
    final directory = Directory('test/fixtures/academic_readable');

    test('wrap only the archived DataList result tables', () {
      final expected = <String, List<String>>{
        'glxk_xqxk_xqxk_cszt': ['ContentPlaceHolder1_DataList_xxk'],
        'glxk_xxk_xxk_cszt': ['ContentPlaceHolder1_DataList_xxk'],
        'glxk_cxxk_cxxk_cszt': [
          'ContentPlaceHolder1_DataList_xxk',
          'ContentPlaceHolder1_DataList_mt',
        ],
        'glxk_erzyxk_erzyxk_cszt': [],
        'glsq_hksq_hkapplication': [
          'ContentPlaceHolder1_DataList_mt',
          'ContentPlaceHolder1_DataList_xxk',
        ],
        'glsq_jssq_classroomapplication': ['ContentPlaceHolder1_DataList_xxk'],
        'glsq_fxsq_fxapplication': [
          'ContentPlaceHolder1_DataList_xxk',
          'ContentPlaceHolder1_DataList_mt',
        ],
        'glsq_mxsq_mxapplication': ['ContentPlaceHolder1_DataList_xxk'],
        'glsq_zzysq_zzyapplication': ['ContentPlaceHolder1_DataList_xxk'],
        'glsq_xftd_xftd_cszt': ['ContentPlaceHolder1_DataList_xxk'],
        'glsq_majordistribution_major_cszt': [
          'ContentPlaceHolder1_DataList_mt',
        ],
        'glsq_xxzcy_xxzcy_cszt': ['ContentPlaceHolder1_DataList_xxk'],
      };

      for (final entry in expected.entries) {
        final file = File('${directory.path}/${entry.key}.html');
        final document = html.parse(file.readAsStringSync());
        final selected = document
            .querySelectorAll(kAcademicPortalDataTableSelector)
            .map((table) => table.id)
            .toList();
        expect(selected, entry.value, reason: entry.key);
        expect(
          document.querySelector('form#form1'),
          isNotNull,
          reason: entry.key,
        );
      }
    });

    test('classroom application filter table is marked, not moved', () {
      final document = html.parse(
        File('${directory.path}/glsq_jssq_classroomapplication.html')
            .readAsStringSync(),
      );
      expect(
        document.querySelector('form#form1 table #ContentPlaceHolder1_DDL_xy'),
        isNotNull,
      );
      expect(
        document.querySelectorAll('form#form1 input[type="submit"]').length,
        greaterThanOrEqualTo(2),
      );
    });
  });
}
