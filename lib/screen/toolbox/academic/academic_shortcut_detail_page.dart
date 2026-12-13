import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/hooks/use_async_data.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/academic_readable_page.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/service/api/academic_readable_service.dart';

class AcademicShortcutDetailPage extends HookWidget {
  const AcademicShortcutDetailPage({
    super.key,
    required this.args,
    this.loadPage,
  });

  final AcademicReadableArgs args;
  final Future<AcademicReadablePage> Function(String path)? loadPage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final data = useAsyncData<AcademicReadablePage>(
      () => (loadPage ?? AcademicReadableService().fetch)(args.path),
    );
    final page = data.data;
    final hasPage = page != null;

    Future<void> openOriginal() async {
      await context.pushNamed(
        AppRoutes.webview,
        arguments: WebViewArgs(
          url: AcademicReadableService.originalUrl(args.path),
          title: args.title,
        ),
      );
      if (!context.mounted) return;
      await data.refresh();
    }

    return AppScaffold(
      appBar: AppBar(
        title: Text(args.title),
        actions: [
          IconButton(
            tooltip: l10n.refresh,
            onPressed: data.loading ? null : data.refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          if (data.error != null && hasPage)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
              child: Row(
                children: [
                  Expanded(child: Text(l10n.academicPageUnavailable)),
                  TextButton(onPressed: data.refresh, child: Text(l10n.retry)),
                ],
              ),
            ),
          Expanded(
            child: ToolPageWrapper(
              loading: data.loading && !hasPage,
              error: hasPage || data.error == null
                  ? null
                  : l10n.academicPageUnavailable,
              hasData: hasPage,
              refreshTime: data.updatedAt,
              emptyText: l10n.academicPageNoContent,
              onRefresh: data.refresh,
              slivers: [
                if (page != null) ...[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    sliver: SliverList.list(
                      children: [
                        if (page.title.isNotEmpty && page.title != args.title)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Text(
                              page.title,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                        if (page.hasInteractiveContent)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: AppInfoCard(
                              margin: EdgeInsets.zero,
                              title: Text(l10n.academicPageActionsHint),
                            ),
                          ),
                        if (page.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Text(l10n.academicPageNoContent),
                          ),
                      ],
                    ),
                  ),
                  for (final section in page.sections)
                    SliverPadding(
                      padding: section is AcademicReadableTableSection
                          ? const EdgeInsets.only(bottom: 16)
                          : const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      sliver: switch (section) {
                        AcademicReadableHeadingSection(:final text) =>
                          SliverToBoxAdapter(
                            child: Text(
                              text,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        AcademicReadableParagraphSection(:final text) =>
                          SliverToBoxAdapter(
                            child: Text(
                              text,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          ),
                        AcademicReadableTableSection() => _ReadableRecords(
                          section: section,
                        ),
                      },
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomBar(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: TextButton.icon(
            onPressed: openOriginal,
            icon: const Icon(Icons.open_in_new),
            label: Text(l10n.openOriginalAcademicPage),
          ),
        ),
      ),
    );
  }
}

/// HTML table geometry is used to pair values with their labels. The reading
/// surface presents one course/application per card, in a vertical flow.
class _ReadableRecords extends StatelessWidget {
  const _ReadableRecords({required this.section});

  final AcademicReadableTableSection section;

  @override
  Widget build(BuildContext context) {
    final records = _records(section);
    final theme = Theme.of(context);
    return SliverMainAxisGroup(
      slivers: [
        if (section.caption case final caption?)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            sliver: SliverToBoxAdapter(
              child: Text(caption, style: theme.textTheme.titleSmall),
            ),
          ),
        if (records.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: Text(
                AppLocalizations.of(context)!.noData,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          AppSliverList(
            itemCount: records.length,
            itemBuilder: (context, index) =>
                _RecordContent(record: records[index]),
          ),
      ],
    );
  }
}

class _RecordContent extends StatelessWidget {
  const _RecordContent({required this.record});

  final _Record record;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = record.summary;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Text(record.title, style: theme.textTheme.titleMedium),
              ),
              if (record.status case final status?)
                Flexible(
                  flex: 2,
                  fit: FlexFit.tight,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12, top: 2),
                    child: Text(
                      status.value,
                      textAlign: TextAlign.right,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (summary.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                summary,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          if (record.details.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final largeText =
                      MediaQuery.textScalerOf(context).scale(14) > 19;
                  final columns = largeText || constraints.maxWidth < 280
                      ? 1
                      : constraints.maxWidth >= 640
                      ? 3
                      : 2;
                  final width =
                      (constraints.maxWidth - (columns - 1) * 16) / columns;
                  return Wrap(
                    spacing: 16,
                    runSpacing: 14,
                    children: [
                      for (final field in record.details)
                        SizedBox(
                          width: field.fullWidth ? constraints.maxWidth : width,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (field.label.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Text(
                                    field.label,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: theme
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                  ),
                                ),
                              Text(
                                field.value,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _Record {
  const _Record({
    required this.title,
    required this.fields,
    this.titleField,
    this.status,
  });

  final String title;
  final _Field? titleField;
  final _Field? status;
  final List<_Field> fields;

  static const summaryLabels = {'课程类型', '选修类型', '修读类别', '学分', '学时'};

  String get summary => fields
      .where(
        (field) =>
            !identical(field, titleField) &&
            summaryLabels.contains(field.label),
      )
      .map(
        (field) => const {'学分', '学时'}.contains(field.label)
            ? '${field.value} ${field.label}'
            : field.value,
      )
      .join(' · ');

  List<_Field> get details {
    final remaining = fields
        .where(
          (field) =>
              !identical(field, titleField) &&
              !identical(field, status) &&
              !summaryLabels.contains(field.label),
        )
        .toList();
    bool primary(_Field field) =>
        RegExp(r'教师|老师|上课时间|考试时间|地点').hasMatch(field.label);
    return [
      ...remaining.where(primary),
      ...remaining.where((field) => !primary(field)),
    ];
  }
}

class _Field {
  const _Field(this.label, this.value);
  final String label;
  final String value;

  bool get fullWidth =>
      value.contains('\n') ||
      value.runes.length > 36 ||
      RegExp(r'教师|老师').hasMatch(label) && value.runes.length > 10 ||
      RegExp(r'时间|地点|理由|事由|备注|条件|站点').hasMatch(label);
}

List<_Record> _records(AcademicReadableTableSection table) {
  final headers = List<String>.filled(table.columnCount, '');
  var headerRows = 0;
  for (final row in table.rows) {
    if (!row.cells.every((cell) => cell.isHeader)) break;
    headerRows++;
    for (final cell in row.cells) {
      final label = _label(cell.text);
      for (
        var column = cell.columnIndex;
        column < cell.columnIndex + cell.colSpan && column < headers.length;
        column++
      ) {
        if (column >= 0 && label.isNotEmpty) headers[column] = label;
      }
    }
  }
  final records = <_Record>[];
  final pendingSpans = <int, (AcademicReadableTableCell, int)>{};
  for (final row in table.rows.skip(headerRows)) {
    final cells = {
      for (final entry in pendingSpans.entries) entry.key: entry.value.$1,
    };
    pendingSpans.updateAll((_, span) => (span.$1, span.$2 - 1));
    pendingSpans.removeWhere((_, span) => span.$2 == 0);
    for (final cell in row.cells) {
      cells[cell.columnIndex] = cell;
      if (cell.rowSpan > 1) {
        pendingSpans[cell.columnIndex] = (cell, cell.rowSpan - 1);
      }
    }
    final orderedCells = cells.values.toList()
      ..sort(
        (first, second) => first.columnIndex.compareTo(second.columnIndex),
      );
    final fields = <_Field>[];
    for (final cell in orderedCells) {
      final value = cell.text.trim();
      if (value.isEmpty || _action(value)) continue;
      final label = cell.columnIndex < headers.length && cell.columnIndex >= 0
          ? headers[cell.columnIndex]
          : '';
      if (label == '操作') continue;
      if (RegExp(r'教学大纲|授课计划|培养方案').hasMatch(label) && _label(value) == label) {
        continue;
      }
      fields.add(_Field(label, value));
    }
    if (fields.isEmpty) continue;
    _Field? titleField;
    for (final preferred in [
      '课程名称',
      '论文题目',
      '申请转入专业',
      '申请辅修专业',
      '专业',
      '补办证件类型',
      '站点变更',
      '申请地点',
      '大类',
    ]) {
      titleField = fields
          .where((field) => field.label == preferred)
          .firstOrNull;
      if (titleField != null) break;
    }
    titleField ??=
        fields.where((field) => field.label.isEmpty).firstOrNull ??
        fields.first;
    final status = fields
        .where(
          (field) =>
              !identical(field, titleField) &&
              field.label.contains('状态') &&
              field.value.runes.length <= 16,
        )
        .firstOrNull;
    records.add(
      _Record(
        title: titleField.value,
        titleField: titleField,
        status: status,
        fields: fields,
      ),
    );
  }
  return records;
}

String _label(String text) =>
    text.split(RegExp(r'[（(]')).first.replaceAll(RegExp(r'\s+'), '').trim();

bool _action(String text) => RegExp(
  r'^(?:查看(?:详情)?|详情|编辑|删除|新增|选择|报名|提交|办理|下载|'
  r'打印|申请|退选|撤销|撤回|修改|确认|取消|操作|返回|首页)$',
).hasMatch(text);
