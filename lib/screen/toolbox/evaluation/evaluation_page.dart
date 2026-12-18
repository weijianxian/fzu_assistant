import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/evaluation.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/toolbox/evaluation/evaluation_captcha_dialog.dart';
import 'package:fzu_assistant/screen/toolbox/evaluation/widgets/evaluation_teacher_card.dart';
import 'package:fzu_assistant/service/api/academic_service.dart';

class EvaluationPage extends HookWidget {
  const EvaluationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final service = useMemoized(() => AcademicService());
    final oneKeyTrigger = useState(0);

    return DefaultTabController(
      length: 2,
      child: AppScaffold(
        appBar: AppBar(
          title: Text(l10n.evaluation),
          actions: [
            IconButton(
              icon: const Icon(Icons.done_all),
              tooltip: '一键填写',
              onPressed: () => oneKeyTrigger.value++,
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.evalTabXqxk),
              Tab(text: l10n.evalTabScore),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _EvaluationTab(
              type: 'xqxk',
              service: service,
              oneKeyTrigger: oneKeyTrigger,
            ),
            _EvaluationTab(
              type: 'score',
              service: service,
              oneKeyTrigger: oneKeyTrigger,
            ),
          ],
        ),
      ),
    );
  }
}

class _EvaluationTab extends HookWidget {
  final String type;
  final AcademicService service;
  final ValueNotifier<int> oneKeyTrigger;

  const _EvaluationTab({
    required this.type,
    required this.service,
    required this.oneKeyTrigger,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final teachers = useState<List<EvaluationTeacher>>([]);
    final textbooks = useState<List<TextbookEvaluation>>([]);
    final loading = useState(true);
    final error = useState<String?>(null);
    final refreshTime = useState<DateTime?>(null);

    final scores = useState<List<String>>([]);
    final selectedComments = useState<List<int?>>([]);
    final customComments = useState<List<String>>([]);

    Future<void> load({bool textbooksOnly = false}) async {
      loading.value = true;
      error.value = null;
      try {
        final data = await service.getPendingEvaluations(type);
        if (!context.mounted) return;
        textbooks.value = data.textbooks;
        if (!textbooksOnly) {
          teachers.value = data.teachers;
          scores.value = List.filled(data.teachers.length, '');
          selectedComments.value = List.filled(data.teachers.length, null);
          customComments.value = List.filled(data.teachers.length, '');
        }
        refreshTime.value = DateTime.now();
        error.value = null;
      } catch (e) {
        if (!context.mounted) return;
        error.value = e.toString();
      }
      if (context.mounted) loading.value = false;
    }

    useEffect(() {
      load();
      return null;
    }, []);

    // 一键填写
    useEffect(() {
      if (oneKeyTrigger.value == 0) return null;
      if (teachers.value.isEmpty) return null;
      final rng = Random();
      scores.value = List.filled(teachers.value.length, '100');
      selectedComments.value = List.generate(
        teachers.value.length,
        (_) => rng.nextInt(defaultComments.length),
      );
      customComments.value = List.filled(teachers.value.length, '');
      return null;
    }, [oneKeyTrigger.value]);

    void submitSingle(int i) {
      final commentIdx = selectedComments.value[i];
      final comment = commentIdx == defaultComments.length
          ? customComments.value[i]
          : defaultComments[commentIdx!];
      showEvaluationCaptchaDialog(context, service, [
        EvaluationSubmitItem(
          teacher: teachers.value[i],
          score: scores.value[i],
          comment: comment,
        ),
      ], load);
    }

    Future<void> submitAll() async {
      final toSubmit = <EvaluationSubmitItem>[];
      for (var i = 0; i < teachers.value.length; i++) {
        if (scores.value[i].isEmpty) continue;
        final commentIdx = selectedComments.value[i];
        if (commentIdx == null) continue;
        if (commentIdx == defaultComments.length &&
            customComments.value[i].isEmpty) {
          continue;
        }
        final comment = commentIdx == defaultComments.length
            ? customComments.value[i]
            : defaultComments[commentIdx];
        toSubmit.add(
          EvaluationSubmitItem(
            teacher: teachers.value[i],
            score: scores.value[i],
            comment: comment,
          ),
        );
      }

      if (toSubmit.isEmpty) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.evalNoFilled)));
        return;
      }

      showEvaluationCaptchaDialog(context, service, toSubmit, load);
    }

    return AppScaffold(
      body: ToolPageWrapper(
        onRefresh: load,
        loading: loading.value,
        error: error.value,
        refreshTime: refreshTime.value,
        hasData: teachers.value.isNotEmpty || textbooks.value.isNotEmpty,
        emptyText: l10n.noEvaluationData,
        slivers: [
          if (teachers.value.isNotEmpty)
            AppSliverList(
              itemCount: teachers.value.length,
              itemBuilder: (context, i) => EvaluationTeacherCard(
                teacher: teachers.value[i],
                score: scores.value[i],
                selectedComment: selectedComments.value[i],
                customComment: customComments.value[i],
                onScoreChanged: (v) {
                  final newList = List<String>.from(scores.value);
                  newList[i] = v;
                  scores.value = newList;
                },
                onCommentChanged: (idx) {
                  final newList = List<int?>.from(selectedComments.value);
                  newList[i] = idx;
                  selectedComments.value = newList;
                },
                onCustomCommentChanged: (v) {
                  final newList = List<String>.from(customComments.value);
                  newList[i] = v;
                  customComments.value = newList;
                },
                onSubmit: () => submitSingle(i),
              ),
            ),
          if (textbooks.value.isNotEmpty)
            AppSliverList(
              title: l10n.textbookEvaluation,
              itemCount: textbooks.value.length,
              itemBuilder: (context, index) {
                final textbook = textbooks.value[index];
                return ListTile(
                  title: Text(
                    textbook.courseName.isEmpty
                        ? l10n.textbookEvaluation
                        : textbook.courseName,
                  ),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () async {
                    await context.pushNamed(
                      AppRoutes.webview,
                      arguments: WebViewArgs(
                        url: textbook.form.toString(),
                        title: l10n.textbookEvaluation,
                      ),
                    );
                    if (context.mounted) await load(textbooksOnly: true);
                  },
                );
              },
            ),
        ],
      ),
      bottomNavigationBar: teachers.value.isNotEmpty
          ? AppBottomBar(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AppDivider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: FilledButton.icon(
                      onPressed: submitAll,
                      icon: const Icon(Icons.send),
                      label: Text(l10n.evalSubmitAll),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                  ),
                ],
              ),
            )
          : null,
    );
  }
}
