import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:fzu_assistant/model/academic_readable_page.dart';
import 'package:fzu_assistant/service/api/academic_readable_parser.dart';

void main() {
  group('真实登录页面的脱敏 DOM 回归样本', () {
    const columnsByPath = {
      'glxk_xqxk_xqxk_cszt': [13],
      'glxk_xxk_xxk_cszt': [11, 13],
      'glxk_cxxk_cxxk_cszt': [11, 12],
      'glxk_erzyxk_erzyxk_cszt': <int>[],
      'glsq_zzysq_zzyapplication': [9],
      'glsq_hksq_hkapplication': [10, 12],
      'glsq_mxsq_mxapplication': [10],
      'glsq_fxsq_fxapplication': [9, 5],
      'glsq_jssq_classroomapplication': [12],
      'glsq_xftd_xftd_cszt': [7],
      'glsq_majordistribution_major_cszt': [3],
      'glsq_xxzcy_xxzcy_cszt': [8],
      'xszfk_xsz_bk': [7],
      'xszfk_xsz_bfk': [7],
      'xszfk_xsz_gg': [7],
      'bylw_bylw_list': [9],
    };
    for (final entry in columnsByPath.entries) {
      test(entry.key, () {
        final html = File('test/fixtures/academic_readable/${entry.key}.html')
            .readAsStringSync();
        final page = AcademicReadableParser.parseHtml(html);
        final tables = page.sections
            .whereType<AcademicReadableTableSection>()
            .toList();
        expect(page.title, isNotEmpty);
        expect(page.sections, isNotEmpty);
        expect(tables.map((table) => table.columnCount), entry.value);
        expect(
          tables.every(
            (table) => table.rows.first.cells.every((cell) => cell.isHeader),
          ),
          isTrue,
        );
        expect(
          RegExp(r'(?:href="(?!#)|src=|onclick=|value=|__VIEWSTATE|<script)')
              .hasMatch(html),
          isFalse,
          reason: 'Regression fixtures must not contain credentials or links',
        );
        if (entry.key == 'glxk_xqxk_xqxk_cszt') {
          expect(tables.single.rows, hasLength(16));
        }
        if (entry.key == 'glsq_hksq_hkapplication') {
          expect(tables.first.rows, hasLength(7));
        }
        if (entry.key == 'glxk_erzyxk_erzyxk_cszt') {
          // The empty summary must not become a list of orphan column labels.
          expect(page.sections, hasLength(2));
        }
      });
    }
  });

  test('空学分汇总保留 Label7 说明且不展示孤立字段名', () {
    const notice = '请在本周五前提交申请';
    final page = AcademicReadableParser.parseHtml('''
      <form id="form1">
        <table id="table2"><tr><td><span id="LB_bt">申请</span></td></tr></table>
        <table>
          <tr><td colspan="8"><span id="ContentPlaceHolder1_Label_title"></span></td></tr>
          <tr><td>学分</td><td><span id="ContentPlaceHolder1_Label01"></span></td></tr>
          <tr><td colspan="8"><span id="ContentPlaceHolder1_Label7">$notice</span></td></tr>
        </table>
      </form>
    ''');
    expect(page.sections, hasLength(1));
    expect(
      (page.sections.single as AcademicReadableParagraphSection).text,
      notice,
    );
  });

  test('有学分汇总时只保留一次 Label7 说明并维持顺序', () {
    const notice = '请核对学分后提交';
    final page = AcademicReadableParser.parseHtml('''
      <form id="form1">
        <table id="table2"><tr><td><span id="LB_bt">学分</span></td></tr></table>
        <table>
          <tr><td colspan="8"><span id="ContentPlaceHolder1_Label_title">学分汇总</span></td></tr>
          <tr><td>类别</td><td>学分</td></tr>
          <tr><td>已修</td><td><span id="ContentPlaceHolder1_Label01">4</span></td></tr>
          <tr><td colspan="8"><span id="ContentPlaceHolder1_Label7">$notice</span></td></tr>
        </table>
      </form>
    ''');
    expect(page.sections, hasLength(2));
    final table = page.sections.first as AcademicReadableTableSection;
    expect(table.caption, '学分汇总');
    expect(table.rows.last.cells.map((cell) => cell.text), ['已修', '4']);
    expect(
      (page.sections.last as AcademicReadableParagraphSection).text,
      notice,
    );
  });

  test('旧版 DataList 的标题和空结果行不参与列数推断', () {
    final page = AcademicReadableParser.parseHtml('''
      <html><head><title></title></head><body><form id="form1">
        <table id="table2"><tr><td>
          <div class="titlebt"><span id="LB_bt">转专业申请</span></div>
        </td></tr></table>
        <table id="ContentPlaceHolder1_DataList_xxk">
          <tr><td colspan="2"></td></tr>
          <tr><td colspan="11">申请记录</td></tr>
          <tr><td>申请学期</td><td>专业</td><td>状态</td></tr>
          <tr><td colspan="2"></td></tr>
          <tr><td colspan="10">
            <span id="ContentPlaceHolder1_DataList_xxk_LB_Empty">
              暂无申请记录
            </span>
          </td></tr>
        </table>
      </form></body></html>
    ''');
    expect(page.title, '转专业申请');
    expect(page.sections, hasLength(2));
    final table = page.sections.first as AcademicReadableTableSection;
    expect(table.caption, '申请记录');
    expect(table.columnCount, 3);
    expect(table.rows, hasLength(1));
    expect(
      (page.sections.last as AcademicReadableParagraphSection).text,
      '暂无申请记录',
    );
  });

  test('旧版 DataList 不能把截断的课程行当成说明而丢弃', () {
    for (final brokenRow in [
      '<td>课程甲</td>',
      '<td colspan="3">'
          '<span id="ContentPlaceHolder1_DataList_xxk_LB_kcmc_0">'
          '课程甲</span></td>',
    ]) {
      expect(
        () => AcademicReadableParser.parseHtml('''
          <form id="form1">
            <table id="table2"><tr><td><span id="LB_bt">选课</span></td></tr></table>
            <table id="ContentPlaceHolder1_DataList_xxk">
              <tr><td>课程</td><td>学分</td></tr>
              <tr>$brokenRow</tr>
            </table>
          </form>
        '''),
        throwsFormatException,
      );
    }
  });

  test('按文档顺序保留段落和宽表，排除页面控件与隐藏内容', () {
    final page = AcademicReadableParser.parse(
      html_parser.parse('''
        <html><head><title>站点名称</title></head><body>
          <nav>无关导航</nav>
          <div id="ContentPlaceHolder1">
            <h1>课程计划</h1>
            <input type="hidden" name="__VIEWSTATE" value="SHOULD_NOT_RENDER">
            <script>var hidden = 'SHOULD_NOT_RENDER';</script>
            <div class="breadcrumb">无关路径</div>
            <p>以下为当前学期课程。</p>
            <table id="courseGrid">
              <caption>课程列表</caption>
              <tr><th>课程</th><th>学分</th><th>教师</th><th>教室</th></tr>
              <tr><td>离散数学</td><td>3</td><td>教师甲</td><td>A101</td></tr>
              <tr><td>数据结构</td><td>4</td><td>教师乙</td><td>B202</td></tr>
            </table>
            <p>本表仅供查看。</p>
            <select><option>切换学期</option></select>
          </div>
        </body></html>
      '''),
    );

    expect(page.title, '课程计划');
    expect(page.kind, AcademicReadablePageKind.content);
    expect(page.isEmpty, isFalse);
    expect(page.hasInteractiveContent, isTrue);
    expect(page.sections, hasLength(3));
    expect(
      (page.sections[0] as AcademicReadableParagraphSection).text,
      '以下为当前学期课程。',
    );
    final table = page.sections[1] as AcademicReadableTableSection;
    expect(table.caption, '课程列表');
    expect(table.columnCount, 4);
    expect(table.rows, hasLength(3));
    expect(table.rows.first.cells.map((cell) => cell.text), [
      '课程',
      '学分',
      '教师',
      '教室',
    ]);
    expect(table.rows[2].cells.map((cell) => cell.text), [
      '数据结构',
      '4',
      '教师乙',
      'B202',
    ]);
    expect(
      (page.sections[2] as AcademicReadableParagraphSection).text,
      '本表仅供查看。',
    );
    expect(
      page.sections.whereType<AcademicReadableParagraphSection>().map(
        (section) => section.text,
      ),
      isNot(contains('SHOULD_NOT_RENDER')),
    );
  });

  test('保留跨行跨列及其原始列位置', () {
    final page = AcademicReadableParser.parse(
      html_parser.parse('''
        <div id="ContentPlaceHolder1">
          <h1>学分结构</h1>
          <table>
            <tr><th rowspan="2">模块</th><th colspan="2">学分</th></tr>
            <tr><th>必修</th><th>选修</th></tr>
            <tr><td>基础</td><td>4</td><td>2</td></tr>
          </table>
        </div>
      '''),
    );
    final table = page.sections.single as AcademicReadableTableSection;
    expect(table.columnCount, 3);
    expect(table.rows[0].cells[0].rowSpan, 2);
    expect(table.rows[0].cells[1].colSpan, 2);
    expect(table.rows[0].cells[1].columnIndex, 1);
    expect(table.rows[1].cells.map((cell) => cell.columnIndex), [1, 2]);
    expect(table.rows[2].cells.map((cell) => cell.columnIndex), [0, 1, 2]);
  });

  test('布局表内只提取真正的数据表', () {
    final page = AcademicReadableParser.parse(
      html_parser.parse('''
        <div id="ContentPlaceHolder1">
          <h1>申请记录</h1>
          <table><tr><td>
            <table id="recordsGrid">
              <tr><th>编号</th><th>状态</th></tr>
              <tr><td>01</td><td>已完成</td></tr>
            </table>
          </td></tr></table>
        </div>
      '''),
    );
    final table = page.sections.single as AcademicReadableTableSection;
    expect(table.rows, hasLength(2));
    expect(table.columnCount, 2);
  });

  test('仅操作页标识交互内容，不把表单值当正文', () {
    final page = AcademicReadableParser.parse(
      html_parser.parse('''
        <div id="ContentPlaceHolder1">
          <h1>申请登记</h1>
          <p>请选择项目并提交。</p>
          <form>
            <input type="hidden" value="SHOULD_NOT_RENDER">
            <select><option>项目甲</option></select>
            <input type="text" value="SHOULD_NOT_RENDER">
            <button>提交</button>
          </form>
        </div>
      '''),
    );
    expect(page.isActionOnly, isTrue);
    expect(page.hasInteractiveContent, isTrue);
    expect(page.isEmpty, isFalse);
    expect(page.sections, hasLength(1));
    expect(
      (page.sections.single as AcademicReadableParagraphSection).text,
      '请选择项目并提交。',
    );
  });

  test('没有可读段落的仅操作页仍明确标识且为空', () {
    final page = AcademicReadableParser.parse(
      html_parser.parse('''
        <div id="ContentPlaceHolder1">
          <h1>报名</h1>
          <form><label for="choice">请选择项目</label>
          <select id="choice"><option>项目</option></select>
          <button>确定</button></form>
        </div>
      '''),
    );
    expect(page.isEmpty, isTrue);
    expect(page.isActionOnly, isTrue);
    expect(page.hasInteractiveContent, isTrue);
  });

  test('表格形式的筛选与提交区不误认为数据表', () {
    final page = AcademicReadableParser.parseHtml('''
      <div id="ContentPlaceHolder1">
        <h1>项目申请</h1>
        <table>
          <tr><th colspan="2">申请条件</th></tr>
          <tr><td>学期</td><td><select><option>当前学期</option></select></td></tr>
          <tr><td>类别</td><td><input type="text"></td></tr>
        </table>
        <button>提交</button>
      </div>
    ''');
    expect(page.isActionOnly, isTrue);
    expect(page.hasInteractiveContent, isTrue);
    expect(page.sections.whereType<AcademicReadableTableSection>(), isEmpty);
  });

  test('数据表保留链接标题文字和操作列位置，不保留链接目标', () {
    final page = AcademicReadableParser.parseHtml('''
      <div id="ContentPlaceHolder1">
        <h1>课程列表</h1>
        <table>
          <tr><th>课程</th><th>学分</th><th>操作</th></tr>
          <tr><td><a href="/detail">课程甲</a></td><td>3</td>
              <td><a href="/operation">查看</a></td></tr>
        </table>
      </div>
    ''');
    final table = page.sections.single as AcademicReadableTableSection;
    expect(table.columnCount, 3);
    expect(table.rows.last.cells.map((cell) => cell.text), ['课程甲', '3', '']);
    expect(table.rows.last.cells.map((cell) => cell.columnIndex), [0, 1, 2]);
    expect(page.hasInteractiveContent, isTrue);
  });

  test('标题外的二级标题保留顺序，控件链接地址不进入模型', () {
    final page = AcademicReadableParser.parse(
      html_parser.parse('''
        <div id="ContentPlaceHolder1">
          <h1>办理说明</h1>
          <h2>申请条件</h2>
          <p>具备相应资格的学生可以阅读申请说明。</p>
          <a href="/destination">查看详情</a>
        </div>
      '''),
    );
    expect(page.sections, hasLength(2));
    expect(
      (page.sections.first as AcademicReadableHeadingSection).text,
      '申请条件',
    );
    expect(page.hasInteractiveContent, isTrue);
    expect(
      (page.sections.last as AcademicReadableParagraphSection).text,
      '具备相应资格的学生可以阅读申请说明。',
    );
  });

  test('未知正文和仅含 WebForms 隐藏字段的页面保守失败', () {
    for (final markup in [
      '<html><head><title>站点名称</title></head><body>'
          '<h1>未知结构</h1><p>孤立文字</p></body></html>',
      '<div id="ContentPlaceHolder1"><h1>空页</h1>'
          '<input type="hidden" value="SHOULD_NOT_RENDER"></div>',
      '<div id="ContentPlaceHolder1"><h1>系统登录</h1>'
          '<input type="password"><button>登录</button></div>',
      '<html><body><nav>菜单</nav></body></html>',
    ]) {
      expect(
        () => AcademicReadableParser.parse(html_parser.parse(markup)),
        throwsFormatException,
      );
    }
  });

  test('不完整或非法跨度的宽表失败，不展示部分数据', () {
    for (final rows in [
      '<tr><th>项目</th><th>结果</th></tr>'
          '<tr><td>甲</td></tr>',
      '<tr><th rowspan="3">项目</th><th>结果</th></tr>'
          '<tr><td>通过</td></tr>',
      '<tr><th>项目</th><th>结果</th></tr>'
          '<tr><td colspan="0">甲</td><td>通过</td></tr>',
    ]) {
      expect(
        () => AcademicReadableParser.parseHtml(
          '<div id="ContentPlaceHolder1"><h1>结果</h1>'
          '<table>$rows</table></div>',
        ),
        throwsFormatException,
      );
    }
  });
}
