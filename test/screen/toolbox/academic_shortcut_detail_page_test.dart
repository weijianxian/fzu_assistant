import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/academic_readable_page.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/toolbox/academic/academic_shortcut_detail_page.dart';
import 'package:fzu_assistant/service/api/academic_readable_parser.dart';
import 'package:fzu_assistant/service/app_themes.dart';

void main() {
  const path = 'glxk/xqxk/xqxk_cszt.aspx';
  const title = '选课';

  Future<void> showPage(
    WidgetTester tester, {
    required Future<AcademicReadablePage> Function(String) loadPage,
    void Function(WebViewArgs)? onOpenOriginal,
    InterfaceStyle style = InterfaceStyle.cards,
    Size size = const Size(390, 844),
    TextScaler textScaler = TextScaler.noScaling,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [InterfaceTheme(style: style)]),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: child!,
        ),
        locale: const Locale('zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AcademicShortcutDetailPage(
          args: const AcademicReadableArgs(path: path, title: title),
          loadPage: loadPage,
        ),
        onGenerateRoute: (settings) {
          if (settings.name == AppRoutes.webview) {
            onOpenOriginal?.call(settings.arguments! as WebViewArgs);
          }
          return MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('original-site')),
          );
        },
      ),
    );
    await tester.pumpAndSettle();
  }

  AcademicReadablePage parseRecords(String rows) =>
      AcademicReadableParser.parseHtml('''
        <main><h1>选课</h1><table>
          <tr><th>课程名称</th><th>教师</th></tr>
          $rows
        </table></main>
      ''');

  testWidgets('13列课程数据在390宽页面显示为记录卡片，原网站沿用Cookie', (tester) async {
    WebViewArgs? original;
    var loads = 0;
    await showPage(
      tester,
      onOpenOriginal: (args) => original = args,
      loadPage: (_) async {
        loads++;
        return AcademicReadablePage(
          title: title,
          kind: AcademicReadablePageKind.content,
          hasInteractiveContent: true,
          sections: [
            AcademicReadableTableSection(
              columnCount: 13,
              rows: [
                AcademicReadableTableRow([
                  for (final (index, heading) in [
                    '课程名称',
                    '课程代码',
                    '教师',
                    '学分',
                    '上课时间',
                    '上课地点',
                    '选课类别',
                    '班级',
                    '课程性质',
                    '考核方式',
                    '人数',
                    '备注',
                    '操作',
                  ].indexed)
                    AcademicReadableTableCell(
                      text: heading,
                      columnIndex: index,
                      isHeader: true,
                    ),
                ]),
                AcademicReadableTableRow([
                  for (final (index, value) in [
                    '高等数学',
                    'MATH101',
                    '李老师',
                    '4',
                    '周一 1-2节',
                    '东一101',
                    '必修',
                    '01班',
                    '公共课',
                    '考试',
                    '45',
                    '',
                    '退选',
                  ].indexed)
                    AcademicReadableTableCell(
                      text: value,
                      columnIndex: index,
                      isHeader: false,
                    ),
                ]),
                AcademicReadableTableRow([
                  for (final (index, value) in [
                    '大学英语',
                    'ENGL102',
                    '陈老师',
                    '2',
                    '周三 3-4节',
                    '西二202',
                    '选修',
                    '02班',
                    '公共课',
                    '考查',
                    '36',
                    '',
                    '查看',
                  ].indexed)
                    AcademicReadableTableCell(
                      text: value,
                      columnIndex: index,
                      isHeader: false,
                    ),
                ]),
              ],
            ),
          ],
        );
      },
    );

    final l10n = AppLocalizations.of(
      tester.element(find.byType(AcademicShortcutDetailPage)),
    )!;
    expect(
      find.widgetWithText(TextButton, l10n.academicPageActionsHint),
      findsOneWidget,
    );
    expect(find.byType(AppInfoCard), findsNothing);
    expect(find.textContaining('高等数学'), findsOneWidget);
    expect(find.textContaining('MATH101'), findsOneWidget);
    expect(find.text('备注'), findsNothing);
    expect(find.text('操作'), findsNothing);
    expect(find.text('退选'), findsNothing);
    expect(find.text('查看'), findsNothing);
    expect(
      find.ancestor(
        of: find.textContaining('高等数学'),
        matching: find.byType(Card),
      ),
      findsWidgets,
    );
    await tester.scrollUntilVisible(find.text('大学英语'), 400);
    expect(find.textContaining('大学英语'), findsOneWidget);
    expect(find.textContaining('ENGL102'), findsOneWidget);
    expect(
      find.ancestor(
        of: find.textContaining('大学英语'),
        matching: find.byType(Card),
      ),
      findsWidgets,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ScrollView && widget.scrollDirection == Axis.horizontal,
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.text(l10n.academicPageActionsHint));
    await tester.pumpAndSettle();
    expect(original?.url, 'https://jwcjwxt2.fzu.edu.cn:81/student/$path');
    expect(original?.injectCookies, isTrue);
    expect(find.text('original-site'), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    expect(loads, 2);
  });

  testWidgets('跨行课程与学分带入后续记录且在跨度结束时停止继承', (tester) async {
    final page = AcademicReadableParser.parseHtml('''
      <main><h1>选课</h1><table>
        <tr><th>课程名称</th><th>学分</th><th>教师</th></tr>
        <tr><td rowspan="3">高等数学</td><td rowspan="2">4</td><td>教师甲</td></tr>
        <tr><td>教师乙</td></tr>
        <tr><td>5</td><td>教师丙</td></tr>
        <tr><td>线性代数</td><td>3</td><td>教师丁</td></tr>
      </table></main>
    ''');
    await showPage(tester, loadPage: (_) async => page);
    expect(find.text('高等数学'), findsNWidgets(3));
    expect(find.text('4 学分'), findsNWidgets(2));
    expect(find.text('5 学分'), findsOneWidget);
    expect(find.text('线性代数'), findsOneWidget);
    expect(find.text('3 学分'), findsOneWidget);
    for (final teacher in ['教师甲', '教师乙', '教师丙', '教师丁']) {
      final content = find.ancestor(
        of: find.text(teacher),
        matching: find.byType(AppListItem),
      );
      expect(
        find.descendant(
          of: content,
          matching: find.text(teacher == '教师丁' ? '线性代数' : '高等数学'),
        ),
        findsOneWidget,
      );
    }
    expect(tester.takeException(), isNull);
  });

  for (final style in InterfaceStyle.values) {
    testWidgets('课程记录跟随 ${style.name} 风格的表面、圆角和间隔', (tester) async {
      await showPage(
        tester,
        style: style,
        loadPage: (_) async => parseRecords('''
          <tr><td>高等数学</td><td>教师甲</td></tr>
          <tr><td>线性代数</td><td>教师乙</td></tr>
        '''),
      );
      final cards = find.byType(Card);
      if (style == InterfaceStyle.classic) {
        expect(cards, findsNothing);
      } else {
        expect(cards, findsNWidgets(2));
        final firstCard = tester.widget<Card>(cards.at(0));
        final lastCard = tester.widget<Card>(cards.at(1));
        final firstShape = firstCard.shape! as RoundedRectangleBorder;
        final lastShape = lastCard.shape! as RoundedRectangleBorder;
        final firstRadius = firstShape.borderRadius.resolve(TextDirection.ltr);
        final lastRadius = lastShape.borderRadius.resolve(TextDirection.ltr);
        final innerRadius = style == InterfaceStyle.continuousCards
            ? Radius.zero
            : const Radius.circular(4);
        expect(firstRadius.topLeft.x, greaterThan(innerRadius.x));
        expect(firstRadius.bottomLeft, innerRadius);
        expect(lastRadius.topLeft, innerRadius);
        expect(lastRadius.bottomLeft, firstRadius.topLeft);
        final firstSurface = find.descendant(
          of: cards.at(0),
          matching: find.byType(Material),
        );
        final lastSurface = find.descendant(
          of: cards.at(1),
          matching: find.byType(Material),
        );
        final gap =
            tester.getTopLeft(lastSurface).dy -
            tester.getBottomLeft(firstSurface).dy;
        expect(gap, style == InterfaceStyle.continuousCards ? 0 : 4);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('250 条记录在 ${style.name} 风格下懒加载且能滚到末尾', (tester) async {
      await showPage(
        tester,
        style: style,
        loadPage: (_) async => parseRecords(
          List.generate(
            250,
            (index) => '<tr><td>课程$index</td><td>教师甲</td></tr>',
          ).join(),
        ),
      );
      expect(find.text('课程0'), findsOneWidget);
      expect(find.text('课程249'), findsNothing);
      expect(
        find.textContaining(RegExp(r'^课程\d+$')).evaluate().length,
        lessThan(30),
      );
      await tester.scrollUntilVisible(find.text('课程249'), 5000, maxScrolls: 20);
      expect(find.text('课程249').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final size in [const Size(320, 800), const Size(1000, 600)]) {
      testWidgets('长字段在 ${style.name} 风格 $size 双倍字号下无溢出', (tester) async {
        await showPage(
          tester,
          style: style,
          size: size,
          textScaler: const TextScaler.linear(2),
          loadPage: (_) async => parseRecords('''
            <tr><td>计算机科学与技术专业综合课程设计</td><td>张老师、李老师、陈老师、王老师</td></tr>
            <tr><td>高等数学</td><td>教师甲</td></tr>
          '''),
        );
        expect(find.text('计算机科学与技术专业综合课程设计'), findsOneWidget);
        await tester.scrollUntilVisible(find.text('高等数学'), 350);
        expect(find.text('高等数学').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('刷新失败保留旧内容并提供重试', (tester) async {
    var loads = 0;
    await showPage(
      tester,
      loadPage: (_) async {
        loads++;
        if (loads > 1) throw Exception('offline');
        return AcademicReadablePage(
          title: title,
          kind: AcademicReadablePageKind.content,
          hasInteractiveContent: false,
          sections: [
            AcademicReadableTableSection(
              columnCount: 2,
              rows: [
                AcademicReadableTableRow([
                  const AcademicReadableTableCell(
                    text: '课程名称',
                    columnIndex: 0,
                    isHeader: true,
                  ),
                  const AcademicReadableTableCell(
                    text: '学分',
                    columnIndex: 1,
                    isHeader: true,
                  ),
                ]),
                AcademicReadableTableRow([
                  const AcademicReadableTableCell(
                    text: '高等数学',
                    columnIndex: 0,
                    isHeader: false,
                  ),
                  const AcademicReadableTableCell(
                    text: '4',
                    columnIndex: 1,
                    isHeader: false,
                  ),
                ]),
              ],
            ),
          ],
        );
      },
    );

    expect(find.textContaining('高等数学'), findsOneWidget);
    await tester.tap(find.byTooltip('刷新'));
    await tester.pumpAndSettle();
    expect(loads, 2);
    expect(find.textContaining('高等数学'), findsOneWidget);
    final l10n = AppLocalizations.of(
      tester.element(find.byType(AcademicShortcutDetailPage)),
    )!;
    expect(find.text(l10n.academicPageUnavailable), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);

    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(loads, 3);
    expect(find.textContaining('高等数学'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('申请记录按卡片展示，空字段与操作列省略，说明自然换行', (tester) async {
    const caption = '本表为申请记录；办理操作请进入原网站。此处说明需要在手机宽度内自然换行。';
    await showPage(
      tester,
      loadPage: (_) async => AcademicReadablePage(
        title: '教务申请',
        kind: AcademicReadablePageKind.content,
        hasInteractiveContent: false,
        sections: [
          AcademicReadableTableSection(
            caption: caption,
            columnCount: 5,
            rows: [
              AcademicReadableTableRow([
                const AcademicReadableTableCell(
                  text: '申请类型',
                  columnIndex: 0,
                  isHeader: true,
                ),
                const AcademicReadableTableCell(
                  text: '申请时间',
                  columnIndex: 1,
                  isHeader: true,
                ),
                const AcademicReadableTableCell(
                  text: '状态',
                  columnIndex: 2,
                  isHeader: true,
                ),
                const AcademicReadableTableCell(
                  text: '备注',
                  columnIndex: 3,
                  isHeader: true,
                ),
                const AcademicReadableTableCell(
                  text: '操作',
                  columnIndex: 4,
                  isHeader: true,
                ),
              ]),
              AcademicReadableTableRow([
                const AcademicReadableTableCell(
                  text: '缓考申请',
                  columnIndex: 0,
                  isHeader: false,
                ),
                const AcademicReadableTableCell(
                  text: '2026-11-10',
                  columnIndex: 1,
                  isHeader: false,
                ),
                const AcademicReadableTableCell(
                  text: '待审核',
                  columnIndex: 2,
                  isHeader: false,
                ),
                const AcademicReadableTableCell(
                  text: '',
                  columnIndex: 3,
                  isHeader: false,
                ),
                const AcademicReadableTableCell(
                  text: '撤回',
                  columnIndex: 4,
                  isHeader: false,
                ),
              ]),
              AcademicReadableTableRow([
                const AcademicReadableTableCell(
                  text: '免修申请',
                  columnIndex: 0,
                  isHeader: false,
                ),
                const AcademicReadableTableCell(
                  text: '2026-11-09',
                  columnIndex: 1,
                  isHeader: false,
                ),
                const AcademicReadableTableCell(
                  text: '已通过',
                  columnIndex: 2,
                  isHeader: false,
                ),
                const AcademicReadableTableCell(
                  text: '',
                  columnIndex: 3,
                  isHeader: false,
                ),
                const AcademicReadableTableCell(
                  text: '查看',
                  columnIndex: 4,
                  isHeader: false,
                ),
              ]),
            ],
          ),
        ],
      ),
    );

    expect(find.textContaining('缓考申请'), findsOneWidget);
    expect(find.textContaining('免修申请'), findsOneWidget);
    expect(find.textContaining('待审核'), findsOneWidget);
    expect(find.textContaining('已通过'), findsOneWidget);
    expect(find.text('备注'), findsNothing);
    expect(find.text('操作'), findsNothing);
    expect(find.text('撤回'), findsNothing);
    expect(find.text('查看'), findsNothing);
    expect(tester.getSize(find.text(caption)).width, lessThanOrEqualTo(358));
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ScrollView && widget.scrollDirection == Axis.horizontal,
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('只有表头时显示空记录提示而非空卡片', (tester) async {
    await showPage(
      tester,
      loadPage: (_) async => AcademicReadablePage(
        title: title,
        kind: AcademicReadablePageKind.content,
        hasInteractiveContent: false,
        sections: [
          AcademicReadableTableSection(
            caption: '申请记录',
            columnCount: 10,
            rows: [
              AcademicReadableTableRow([
                for (var index = 0; index < 10; index++)
                  AcademicReadableTableCell(
                    text: '第${index + 1}列',
                    columnIndex: index,
                    isHeader: true,
                  ),
              ]),
            ],
          ),
        ],
      ),
    );

    expect(find.text('暂无数据'), findsOneWidget);
    expect(find.text('申请记录'), findsOneWidget);
    expect(find.text('打开原网站').hitTestable(), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ScrollView && widget.scrollDirection == Axis.horizontal,
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('解析失败只显示通用提示，原网站仍可打开', (tester) async {
    WebViewArgs? original;
    await showPage(
      tester,
      onOpenOriginal: (args) => original = args,
      loadPage: (_) async => throw Exception('private-id=SHOULD_NOT_RENDER'),
    );
    expect(find.textContaining('SHOULD_NOT_RENDER'), findsNothing);
    final l10n = AppLocalizations.of(
      tester.element(find.byType(AcademicShortcutDetailPage)),
    )!;
    expect(find.textContaining(l10n.academicPageUnavailable), findsOneWidget);
    await tester.tap(find.text('打开原网站'));
    await tester.pumpAndSettle();
    expect(original?.injectCookies, isTrue);
  });
}
