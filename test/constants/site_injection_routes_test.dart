import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/constants/injections/academic_portal.dart';
import 'package:fzu_assistant/constants/injections/job_fair_details.dart';
import 'package:fzu_assistant/constants/injections/public_notice_lists.dart';
import 'package:fzu_assistant/constants/injections/public_notices.dart';
import 'package:fzu_assistant/constants/site_injections.dart';

void main() {
  List<SiteInjection> matches(String url) => kSiteInjections
      .where((injection) => RegExp(injection.pattern).hasMatch(url))
      .toList();

  test('only the example.com demo page receives the demo injection', () {
    expect(matches('https://example.com/').single.js, contains('注入成功'));
    expect(matches('https://example.com/?test=1'), hasLength(1));
    expect(matches('https://example.com.evil.test/'), isEmpty);
    expect(matches('http://example.com/'), isEmpty);
    expect(matches('https://example.com/other'), isEmpty);
  });

  test('academic portal rules cover app WebView destinations', () {
    final selection = matches(
      'https://jwcjwxt2.fzu.edu.cn:81/student/glxk/xqxk/xqxk_cszt.aspx?id=SESSION',
    );
    expect(selection.map((rule) => rule.css), contains(kAcademicPortalCss));
    expect(
      selection.map((rule) => rule.css),
      contains(kAcademicPortalFormsCss),
    );

    for (final path in [
      '/student/glsq/hksq/hkapplication.aspx',
      '/student/xszfk/xsz_bk.aspx',
      '/student/bylw/bylw_list.aspx',
      '/student/glbm/lecture/jxjt_cszt.aspx',
      '/jcxx/xsxx/StudentInformation.aspx',
      '/pyfa/pyjh/pyjh_list.aspx',
      '/pyfa/pyjh/pyfa_bzy.aspx',
    ]) {
      expect(
        matches('https://jwcjwxt2.fzu.edu.cn:81$path?id=SESSION')
            .map((rule) => rule.css),
        contains(kAcademicPortalCss),
        reason: path,
      );
    }
  });

  test('academic CSS stays within the official HTTPS portal', () {
    for (final url in [
      'http://jwcjwxt2.fzu.edu.cn:81/student/glsq/hksq/hkapplication.aspx',
      'https://jwcjwxt2.fzu.edu.cn.evil.test:81/student/glsq/hksq/hkapplication.aspx',
      'https://jwcjwxt2.fzu.edu.cn:82/logincheck.asp',
      'https://another.fzu.edu.cn/student/glsq/hksq/hkapplication.aspx',
    ]) {
      expect(matches(url), isEmpty, reason: url);
    }
  });

  test(
    'scoped form and listing rules are reachable in the WebView registry',
    () {
      const portal = 'https://jwcjwxt2.fzu.edu.cn:81';
      final application = matches(
        '$portal/student/glsq/hksq/hkapplication.aspx',
      );
      expect(
        application.map((rule) => rule.css),
        contains(kAcademicPortalFormsCss),
      );
      expect(
        application.map((rule) => rule.js),
        contains(kAcademicPortalFormsJs),
      );
      expect(
        matches('$portal/kkgl/kbcx/kbcx_kjs.aspx').single.css,
        kAcademicPortalEmptyRoomCss,
      );
      for (final path in ['/jxtz.htm', '/jxtz/1.htm', '/bszn.htm']) {
        final rules = matches('https://jwch.fzu.edu.cn$path');
        expect(rules.single.css, kPublicNoticeListCss);
      }
      expect(
        matches('https://jwch.fzu.edu.cn/info/1036/14858.htm').single.css,
        kPublicNoticeCss,
      );
    },
  );

  test('recruiting details receive a phone patch only on official pages', () {
    for (final path in ['zphdetail', 'xjhdetail']) {
      final rules = matches('http://fjrclh.fzu.edu.cn/cms/$path.html?id=115');
      expect(rules.single.css, kJobFairDetailCss);
      expect(rules.single.js, kJobFairDetailViewportJs);
      expect(
        matches('https://fjrclh.fzu.edu.cn/cms/$path.html?flag=1&id=115'),
        hasLength(1),
      );
    }
    for (final url in [
      'http://fjrclh.fzu.edu.cn.evil.test/cms/zphdetail.html?id=115',
      'http://fjrclh.fzu.edu.cn/cmss/zph',
      'http://fjrclh.fzu.edu.cn/cms/zphdetail.html.bak?id=115',
    ]) {
      expect(matches(url), isEmpty, reason: url);
    }
  });
}
