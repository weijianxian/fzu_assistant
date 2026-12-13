import 'package:fzu_assistant/constants/injections/academic_portal.dart';
import 'package:fzu_assistant/constants/injections/course_documents.dart';
import 'package:fzu_assistant/constants/injections/job_fair_details.dart';
import 'package:fzu_assistant/constants/injections/public_notice_lists.dart';
import 'package:fzu_assistant/constants/injections/public_notices.dart';

class SiteInjection {
  final String pattern;
  final String? css;
  final String? js;

  const SiteInjection({required this.pattern, this.css, this.js});
}

const kSiteInjections = <SiteInjection>[
  SiteInjection(
    pattern: r'^https://example\.com/?(?:[?#]|$)',
    css: '#inject-success { color: #15803d; font-size: 20px; }',
    js: '''
      if (!document.getElementById("inject-success")) {
        var result = document.createElement("p");
        result.id = "inject-success";
        result.textContent = "注入成功";
        var firstParagraph = document.body.querySelector("p");
        if (firstParagraph) {
          firstParagraph.before(result);
        } else {
          document.body.appendChild(result);
        }
      }
    ''',
  ),
  // 教务系统的旧版 ASPX 页面仅在手机宽度下改善阅读与横向滚动。
  SiteInjection(
    pattern: r'^https://jwcjwxt2\.fzu\.edu\.cn:81/(?:student/|jcxx/xsxx/|pyfa/pyjh/).+\.aspx(?:[?#]|$)',
    js: kCourseDocumentViewportJs,
    css: kAcademicPortalCss,
  ),
  SiteInjection(
    pattern: kAcademicPortalFormsPattern,
    css: kAcademicPortalFormsCss,
    js: kAcademicPortalFormsJs,
  ),
  SiteInjection(
    pattern: kAcademicPortalEmptyRoomPattern,
    css: kAcademicPortalEmptyRoomCss,
    js: kCourseDocumentViewportJs,
  ),
  SiteInjection(
    pattern: r'^https://jwcjwxt2\.fzu\.edu\.cn:81/jcxx/xsxx/StudentInformation\.aspx(?:[?#]|$)',
    css: kAcademicPortalStudentInformationCss,
  ),
  SiteInjection(
    pattern: r'^https://jwcjwxt2\.fzu\.edu\.cn:81/pyfa/pyjh/(?:pyjh_list|pyfa_bzy)\.aspx(?:[?#]|$)',
    css: kAcademicPortalCultivatePlanCss,
  ),
  // 教学大纲页面移动端优化
  SiteInjection(
    pattern: kTeachingProgramPattern,
    js: kCourseDocumentViewportJs,
    css: kTeachingProgramCss,
  ),
  // 授课计划页面移动端优化
  SiteInjection(
    pattern: kTeachingPlanPattern,
    js: kCourseDocumentViewportJs,
    css: kTeachingPlanCss,
  ),
  // 教务处公开通知正文与文章链接。
  SiteInjection(
    pattern: kPublicNoticePattern,
    js: kPublicNoticeDocumentJs,
    css: kPublicNoticeCss,
  ),
  SiteInjection(pattern: kPublicNoticeListPattern, css: kPublicNoticeListCss),
  // 招聘会和宣讲会官方详情仅在内置 WebView 的手机宽度下适配。
  SiteInjection(
    pattern: kJobFairDetailPattern,
    js: kJobFairDetailViewportJs,
    css: kJobFairDetailCss,
  ),
];
