import 'package:fzu_assistant/model/academic_readable_page.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

/// Extracts display-only content from an already fetched academic page.
///
/// Unsupported or incomplete structures throw [FormatException]. Callers can
/// then offer the original website without showing a misleading partial view.
abstract final class AcademicReadableParser {
  static AcademicReadablePage parseHtml(String html) =>
      parse(html_parser.parse(html));

  static AcademicReadablePage parse(Document document) {
    // These student endpoints use an ASP.NET master page without a content
    // element or document title. LB_bt is the visible title in its chrome.
    final legacyForm = document.querySelector('form#form1');
    final legacyTitle = document.querySelector('table#table2 #LB_bt');
    if (legacyForm != null &&
        legacyTitle != null &&
        legacyForm.querySelector('[id^="ContentPlaceHolder1_"]') != null) {
      return _parseLegacy(legacyForm, _visibleText(legacyTitle));
    }
    final root =
        document.querySelector(
          r'#ContentPlaceHolder1, [id$="_ContentPlaceHolder1"], '
          'main, [role="main"], article, #main, #content, .main-content',
        ) ??
        document.body;
    if (root == null) {
      throw const FormatException('无法识别教务页面内容');
    }
    if (root.querySelector('input[type="password"]') != null) {
      throw const FormatException('无法识别教务页面正文');
    }

    final heading = root.querySelectorAll('h1, h2').where((element) {
      return !_excludedWithin(element, root) &&
          _visibleText(element).isNotEmpty;
    }).firstOrNull;
    final labeledTitle = root
        .querySelectorAll(
          r'[id$="_lblTitle"], [id$="_LabelTitle"], .page-title',
        )
        .where((element) => !_excludedWithin(element, root))
        .map(_visibleText)
        .where((text) => text.isNotEmpty)
        .firstOrNull;
    final title =
        _nonempty(_visibleTextOrEmpty(heading)) ??
        _nonempty(labeledTitle ?? '') ??
        _nonempty(_visibleTextOrEmpty(document.querySelector('title')));
    if (title == null) {
      throw const FormatException('无法识别教务页面标题');
    }

    final sections = <AcademicReadableSection>[];
    _collect(root, title, sections);
    final tables = sections.whereType<AcademicReadableTableSection>().toList();
    final paragraphs = sections
        .whereType<AcademicReadableParagraphSection>()
        .toList();
    final controls = root
        .querySelectorAll(
          'input, select, textarea, button, a[href], a[onclick]',
        )
        .where(
          (element) =>
              !_excludedWithin(element.parent ?? root, root) &&
              !_hidden(element) &&
              element.attributes['type']?.toLowerCase() != 'hidden',
        )
        .isNotEmpty;

    // A plain body without a known content region is not enough evidence to
    // turn arbitrary site chrome into a readable academic page.
    if (root == document.body && tables.isEmpty) {
      throw const FormatException('无法识别教务页面正文');
    }
    if (tables.isNotEmpty) {
      return AcademicReadablePage(
        title: title,
        kind: AcademicReadablePageKind.content,
        hasInteractiveContent: controls,
        sections: sections,
      );
    }
    if (controls && !paragraphs.any((block) => _substantive(block.text))) {
      return AcademicReadablePage(
        title: title,
        kind: AcademicReadablePageKind.actionOnly,
        hasInteractiveContent: true,
        sections: sections,
      );
    }
    if (paragraphs.isNotEmpty) {
      return AcademicReadablePage(
        title: title,
        kind: AcademicReadablePageKind.content,
        hasInteractiveContent: controls,
        sections: sections,
      );
    }
    throw const FormatException('无法识别教务页面正文');
  }

  static AcademicReadablePage _parseLegacy(Element root, String title) {
    if (title.isEmpty || root.querySelector('input[type="password"]') != null) {
      throw const FormatException('无法识别教务页面正文');
    }
    final sections = <AcademicReadableSection>[];
    _collectLegacy(root, sections);
    final controls = root
        .querySelectorAll(
          'input:not([type="hidden"]), select, textarea, button, a[href], '
          'a[onclick]',
        )
        .any(
          (element) =>
              !_excludedWithin(element.parent ?? root, root) &&
              !_hidden(element),
        );
    if (sections.isEmpty && !controls) {
      throw const FormatException('无法识别教务页面正文');
    }
    return AcademicReadablePage(
      title: title,
      kind:
          controls &&
              !sections.any(
                (section) =>
                    section is AcademicReadableTableSection ||
                    section is AcademicReadableParagraphSection &&
                        _substantive(section.text),
              )
          ? AcademicReadablePageKind.actionOnly
          : AcademicReadablePageKind.content,
      hasInteractiveContent: controls,
      sections: sections,
    );
  }

  static void _collectLegacy(
    Element element,
    List<AcademicReadableSection> sections,
  ) {
    if (_excluded(element) || element.id == 'table2') return;
    if (element.localName == 'table') {
      if (element.id.startsWith('ContentPlaceHolder1_DataList_')) {
        _collectLegacyGrid(element, sections);
        return;
      }
      if (element.querySelector('table') == null) {
        // The anonymous credit summary is identified by its server labels,
        // rather than its border, width or position among layout tables.
        if (element.querySelector('#ContentPlaceHolder1_Label_title') != null) {
          final hasValues = element
              .querySelectorAll('[id^="ContentPlaceHolder1_Label"]')
              .any(
                (label) =>
                    label.id != 'ContentPlaceHolder1_Label7' &&
                    _visibleText(label).isNotEmpty,
              );
          if (hasValues) {
            _collectLegacyGrid(element, sections);
          } else {
            final notice = element.querySelector('#ContentPlaceHolder1_Label7');
            if (notice != null) _collectLegacy(notice, sections);
          }
          return;
        }
        if (element.querySelector(
              'input:not([type="hidden"]), select, textarea, button',
            ) !=
            null) {
          // Input tables mix field labels with invalid spans. Keep their
          // standalone instructions; the original site owns form submission.
          for (final instruction in element.querySelectorAll(
            'p, li, blockquote, font, span',
          )) {
            if (instruction.querySelector(
                  'p, li, blockquote, font, span, input, select, textarea',
                ) !=
                null) {
              continue;
            }
            final text = _visibleText(instruction);
            if (_substantive(text)) {
              sections.add(AcademicReadableParagraphSection(text));
            }
          }
          return;
        }
      }
    }
    if (const {
          'p',
          'li',
          'blockquote',
          'div',
          'span',
          'td',
          'font',
          'center',
        }.contains(element.localName) &&
        element.querySelector(
              'table, p, li, blockquote, div, center, '
              'input:not([type="hidden"]), select, textarea, button',
            ) ==
            null) {
      final text = _visibleText(element, excludeActionLinks: true);
      if (text.isNotEmpty) {
        sections.add(AcademicReadableParagraphSection(text));
      }
      return;
    }
    for (final child in element.children) {
      _collectLegacy(child, sections);
    }
  }

  static void _collectLegacyGrid(
    Element table,
    List<AcademicReadableSection> sections,
  ) {
    if (table.querySelector('table') != null) {
      throw const FormatException('教务页面列表结构异常');
    }
    final dataRows = <Element>[];
    final before = <String>[];
    final after = <String>[];
    for (final row in _tableRows(table)) {
      final cells = _rowCells(row);
      final hasRecordField = row
          .querySelectorAll('[id]')
          .any(
            (field) =>
                field.id.startsWith('${table.id}_') &&
                RegExp(r'_\d+$').hasMatch(field.id),
          );
      if (cells.length == 1 &&
          _span(cells.single, 'rowspan') == 1 &&
          !hasRecordField &&
          (_span(cells.single, 'colspan') > 1 ||
              _visibleText(cells.single).isEmpty)) {
        // DataList renders empty separator rows and full-width captions and
        // footnotes with stale colspans (e.g. 13 above a seven-column grid).
        // These rows are outside the data grid, so never infer its width from
        // their spans or pad course records to match them.
        final text = _visibleText(cells.single, excludeActionLinks: true);
        if (text.isNotEmpty) {
          (dataRows.isEmpty ? before : after).add(text);
        }
        continue;
      }
      if (cells.isNotEmpty) dataRows.add(row);
    }
    final caption = before.isEmpty ? null : before.join('\n');
    if (dataRows.isNotEmpty) {
      final parsed = _parseTableRows(
        dataRows,
        caption: caption,
        firstRowIsHeader: true,
      );
      if (parsed != null) sections.add(parsed);
    } else if (caption != null) {
      sections.add(AcademicReadableParagraphSection(caption));
    }
    for (final text in after) {
      sections.add(AcademicReadableParagraphSection(text));
    }
  }

  static void _collect(
    Element element,
    String pageTitle,
    List<AcademicReadableSection> sections,
  ) {
    if (_excluded(element)) return;
    final tag = element.localName;
    if (tag == 'table') {
      final table = _dataTable(element);
      if (table != null) {
        sections.add(table);
        return;
      }
    }
    if (const {'h1', 'h2', 'h3', 'h4'}.contains(tag)) {
      final text = _visibleText(element);
      if (text.isNotEmpty && text != pageTitle) {
        sections.add(AcademicReadableHeadingSection(text));
      }
      return;
    }
    if (const {'p', 'li', 'blockquote'}.contains(tag)) {
      final text = _visibleText(element);
      if (text.isNotEmpty) {
        sections.add(AcademicReadableParagraphSection(text));
      }
      return;
    }
    if (const {
          'div',
          'section',
          'article',
          'main',
          'td',
          'span',
        }.contains(tag) &&
        !element.children.any(
          (child) => const {
            'div',
            'section',
            'article',
            'main',
            'table',
            'h1',
            'h2',
            'h3',
            'h4',
            'p',
            'ul',
            'ol',
            'li',
            'blockquote',
          }.contains(child.localName),
        )) {
      final text = _visibleText(element, excludeActionLinks: true);
      if (text.isNotEmpty) {
        sections.add(AcademicReadableParagraphSection(text));
      }
      return;
    }
    for (final child in element.children) {
      _collect(child, pageTitle, sections);
    }
  }

  static AcademicReadableTableSection? _dataTable(Element table) {
    if (table.querySelector('table') != null) return null;
    final rows = _tableRows(table);
    if (rows.isEmpty) return null;

    final captionText = _nonempty(
      _visibleTextOrEmpty(table.querySelector('caption')),
    );
    final first = rows.first;
    final namedDataTable = RegExp(
      r'(?:data.?list|grid|result|(?:^|[_-])gv(?:[_-]|$))',
      caseSensitive: false,
    ).hasMatch('${table.id} ${table.className}');
    final hasHeader =
        captionText != null ||
        rows.any((row) => row.children.any((cell) => cell.localName == 'th')) ||
        first.querySelector('b, strong') != null ||
        RegExp(
          r'background|header',
          caseSensitive: false,
        ).hasMatch('${first.attributes['style']} ${first.className}');
    if (!hasHeader && !namedDataTable) return null;
    final interactiveCells = table.querySelector(
      'input:not([type="hidden"]), select, textarea, button, a[href], a[onclick]',
    );
    if (interactiveCells != null &&
        !rows
            .skip(1)
            .any(
              (row) =>
                  _rowCells(row)
                      .where(
                        (cell) => _visibleText(
                          cell,
                          excludeActionLinks: true,
                        ).isNotEmpty,
                      )
                      .length >=
                  2,
            )) {
      return null;
    }
    return _parseTableRows(rows, caption: captionText);
  }

  static List<Element> _tableRows(Element table) =>
      table.querySelectorAll('tr').where((row) {
        Element? owner = row.parent;
        while (owner != null && owner.localName != 'table') {
          owner = owner.parent;
        }
        return owner == table && !_excludedWithin(row, table);
      }).toList();

  static List<Element> _rowCells(Element row) => row.children
      .where(
        (cell) =>
            (cell.localName == 'td' || cell.localName == 'th') &&
            !_excluded(cell),
      )
      .toList();

  static AcademicReadableTableSection? _parseTableRows(
    List<Element> rows, {
    String? caption,
    bool firstRowIsHeader = false,
  }) {
    final pendingSpans = <int, int>{};
    final parsedRows = <AcademicReadableTableRow>[];
    final coveredColumns = <Set<int>>[];
    var width = 0;
    var nonemptyCells = 0;
    for (final row in rows) {
      final covered = pendingSpans.keys.toSet();
      pendingSpans.updateAll((_, remaining) => remaining - 1);
      pendingSpans.removeWhere((_, remaining) => remaining == 0);
      final parsedCells = <AcademicReadableTableCell>[];
      var column = 0;
      for (final cell in _rowCells(row)) {
        while (covered.contains(column)) {
          column++;
        }
        final rowSpan = _span(cell, 'rowspan');
        final colSpan = _span(cell, 'colspan');
        if (column + colSpan > 128) {
          throw const FormatException('教务页面表格列数异常');
        }
        for (var index = column; index < column + colSpan; index++) {
          if (!covered.add(index)) {
            throw const FormatException('教务页面表格跨列重叠');
          }
          if (rowSpan > 1) pendingSpans[index] = rowSpan - 1;
        }
        final text = _visibleText(
          cell,
          excludeActionLinks: true,
          preserveLineBreaks: true,
        );
        if (text.isNotEmpty) nonemptyCells++;
        parsedCells.add(
          AcademicReadableTableCell(
            text: text,
            columnIndex: column,
            isHeader:
                cell.localName == 'th' ||
                firstRowIsHeader && parsedRows.isEmpty,
            rowSpan: rowSpan,
            colSpan: colSpan,
          ),
        );
        column += colSpan;
      }
      if (covered.isEmpty) {
        throw const FormatException('教务页面表格存在空行');
      }
      width = width > covered.length ? width : covered.length;
      coveredColumns.add(covered);
      parsedRows.add(AcademicReadableTableRow(parsedCells));
      if (parsedRows.length > 2000) {
        throw const FormatException('教务页面表格行数异常');
      }
    }
    if (pendingSpans.isNotEmpty ||
        width < 2 ||
        coveredColumns.any(
          (covered) =>
              covered.length != width ||
              List.generate(
                width,
                (index) => index,
              ).any((index) => !covered.contains(index)),
        )) {
      throw const FormatException('教务页面表格结构不完整');
    }
    if (nonemptyCells == 0) return null;
    return AcademicReadableTableSection(
      caption: caption,
      columnCount: width,
      rows: parsedRows,
    );
  }

  static int _span(Element element, String name) {
    final raw = element.attributes[name];
    if (raw == null) return 1;
    final span = int.tryParse(raw);
    if (span == null || span < 1 || span > 128) {
      throw const FormatException('教务页面表格跨行列异常');
    }
    return span;
  }

  static bool _substantive(String text) {
    if (RegExp(r'^(请|选择|点击|填写|提交|查询|办理|保存|申请|输入)').hasMatch(text)) {
      return false;
    }
    return text.runes.length >= 24;
  }

  static String? _nonempty(String value) {
    final text = _normalize(value);
    return text.isEmpty ? null : text;
  }

  static String _visibleTextOrEmpty(Element? element) =>
      element == null ? '' : _visibleText(element);

  static String _visibleText(
    Element element, {
    bool excludeActionLinks = false,
    bool preserveLineBreaks = false,
  }) {
    final buffer = StringBuffer();
    void visit(Node node) {
      if (node is Text) {
        buffer.write(node.data);
        buffer.write(' ');
      } else if (node is Element) {
        if (_excluded(node) ||
            (excludeActionLinks &&
                node.localName == 'a' &&
                _actionLabel(_normalize(node.text)))) {
          return;
        }
        if (preserveLineBreaks && node.localName == 'br') {
          buffer.write('\n');
          return;
        }
        for (final child in node.nodes) {
          visit(child);
        }
      }
    }

    visit(element);
    if (preserveLineBreaks) {
      return buffer
          .toString()
          .split('\n')
          .map(_normalize)
          .where((line) => line.isNotEmpty)
          .join('\n');
    }
    return _normalize(buffer.toString());
  }

  static String _normalize(String value) =>
      value.replaceAll(RegExp(r'[\s\u00a0]+'), ' ').trim();

  static bool _actionLabel(String text) => RegExp(
    r'^(?:查看(?:详情|教材|培养方案)?|详情|编辑|删除|新增|选择|报名|提交|办理|下载|'
    r'打印|申请|开始|进入|确认|取消|操作|返回|首页|上一页|下一页|'
    r'教学大纲|授课计划|培养方案)$',
  ).hasMatch(text);

  static bool _excludedWithin(Element element, Element root) {
    Element? current = element;
    while (current != null) {
      if (_excluded(current)) return true;
      if (current == root) break;
      current = current.parent;
    }
    return false;
  }

  static bool _excluded(Element element) {
    if (const {
      'script',
      'style',
      'noscript',
      'template',
      'nav',
      'header',
      'footer',
      'aside',
      'input',
      'select',
      'option',
      'textarea',
      'button',
      'label',
      'iframe',
      'svg',
      'canvas',
      'object',
    }.contains(element.localName)) {
      return true;
    }
    if (_hidden(element) ||
        element.attributes['role'] == 'navigation' ||
        element.attributes['role'] == 'presentation') {
      return true;
    }
    return RegExp(
      r'(?:^|[\s_-])(?:nav|menu|sidebar|breadcrumb|pager|pagination|toolbar|'
      r'footer|header|topbar|hidden|sr-only|visually-hidden|d-none)'
      r'(?:$|[\s_-])',
      caseSensitive: false,
    ).hasMatch('${element.id} ${element.className}');
  }

  static bool _hidden(Element element) =>
      element.attributes.containsKey('hidden') ||
      element.attributes['aria-hidden'] == 'true' ||
      RegExp(
        r'(?:display\s*:\s*none|visibility\s*:\s*hidden)',
        caseSensitive: false,
      ).hasMatch(element.attributes['style'] ?? '');
}
