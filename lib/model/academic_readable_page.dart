/// Read-only content extracted from an academic WebForms page.
///
/// This model intentionally contains no link targets, form values or session
/// identifiers. The original website entry is owned by the calling screen.
enum AcademicReadablePageKind { content, actionOnly }

class AcademicReadablePage {
  AcademicReadablePage({
    required this.title,
    required this.kind,
    required this.hasInteractiveContent,
    required List<AcademicReadableSection> sections,
  }) : sections = List.unmodifiable(sections);

  final String title;
  final AcademicReadablePageKind kind;
  final bool hasInteractiveContent;
  final List<AcademicReadableSection> sections;

  bool get isEmpty => sections.isEmpty;
  bool get isActionOnly => kind == AcademicReadablePageKind.actionOnly;
}

sealed class AcademicReadableSection {
  const AcademicReadableSection();
}

class AcademicReadableHeadingSection extends AcademicReadableSection {
  const AcademicReadableHeadingSection(this.text);

  final String text;
}

class AcademicReadableParagraphSection extends AcademicReadableSection {
  const AcademicReadableParagraphSection(this.text);

  final String text;
}

/// Source geometry pairs field labels with values for native record cards.
class AcademicReadableTableSection extends AcademicReadableSection {
  AcademicReadableTableSection({
    required this.columnCount,
    required List<AcademicReadableTableRow> rows,
    this.caption,
  }) : rows = List.unmodifiable(rows);

  final String? caption;
  final int columnCount;
  final List<AcademicReadableTableRow> rows;
}

class AcademicReadableTableRow {
  AcademicReadableTableRow(List<AcademicReadableTableCell> cells)
    : cells = List.unmodifiable(cells);

  final List<AcademicReadableTableCell> cells;
}

class AcademicReadableTableCell {
  const AcademicReadableTableCell({
    required this.text,
    required this.columnIndex,
    required this.isHeader,
    this.rowSpan = 1,
    this.colSpan = 1,
  });

  final String text;
  final int columnIndex;
  final bool isHeader;
  final int rowSpan;
  final int colSpan;
}
