import 'dart:collection';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/common/utils/error_message.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/evaluation.dart';
import 'package:fzu_assistant/screen/toolbox/evaluation/evaluation_captcha_dialog.dart';
import 'package:fzu_assistant/screen/toolbox/evaluation/widgets/evaluation_teacher_card.dart';
import 'package:fzu_assistant/service/api/evaluation_service.dart';

class EvaluationPage extends HookWidget {
  const EvaluationPage({super.key, this.service, this.showTextbooks = false});

  final EvaluationService? service;
  final bool showTextbooks;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final evaluationService = useMemoized(
      () => service ?? EvaluationService(),
      [service],
    );
    final selectionFill = useValueNotifier<VoidCallback?>(null);
    final gradeFill = useValueNotifier<VoidCallback?>(null);

    return DefaultTabController(
      length: 2,
      initialIndex: showTextbooks ? 1 : 0,
      child: AppScaffold(
        appBar: AppBar(
          title: Text(l10n.evaluation),
          actions: [
            HookBuilder(
              builder: (context) {
                final tabs = useListenable(DefaultTabController.of(context));
                final fill = useValueListenable(
                  tabs.index == 0 ? selectionFill : gradeFill,
                );
                return IconButton(
                  icon: const Icon(Icons.done_all),
                  tooltip: l10n.fillTeacherEvaluations,
                  onPressed: fill,
                );
              },
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.evalTabXqxk),
              Tab(text: l10n.marksQuery),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _EvaluationTab(
              type: 'xqxk',
              service: evaluationService,
              fillAction: selectionFill,
            ),
            _EvaluationTab(
              type: 'score',
              service: evaluationService,
              fillAction: gradeFill,
            ),
          ],
        ),
      ),
    );
  }
}

extension on EvaluationTeacher {
  // Form parameters may be reordered and the session id changes on renewal.
  Uri get form => Uri(
    pathSegments: [courseName, teacherName],
    queryParameters: SplayTreeMap.of(params)..remove('id'),
  );
}

typedef _TeacherDraft = ({
  String score,
  int? selectedComment,
  String customComment,
});

const _TeacherDraft _emptyDraft = (
  score: '',
  selectedComment: null,
  customComment: '',
);

class _EvaluationTab extends HookWidget {
  final String type;
  final EvaluationService service;
  final ValueNotifier<VoidCallback?> fillAction;

  const _EvaluationTab({
    required this.type,
    required this.service,
    required this.fillAction,
  });

  @override
  Widget build(BuildContext context) {
    useAutomaticKeepAlive();
    final l10n = AppLocalizations.of(context)!;
    final teachers = useState<List<EvaluationTeacher>>([]);
    final textbooks = useState<List<TextbookEvaluation>>([]);
    final teacherDrafts = useState(<Uri, _TeacherDraft>{});
    final drafts = useState(<Uri, TextbookFeedback>{});
    final loading = useState(true);
    final error = useState<String?>(null);
    final refreshTime = useState<DateTime?>(null);
    final submitting = useState(false);
    final request = useRef(0);

    void fillTeachers() {
      if (submitting.value || loading.value) return;
      final random = Random();
      teacherDrafts.value = {
        for (final teacher in teachers.value)
          teacher.form: (
            score: '100',
            selectedComment: random.nextInt(defaultComments.length),
            customComment: '',
          ),
      };
    }

    Future<void> load() async {
      if (!context.mounted) return;
      final serial = ++request.value;
      bool current() => context.mounted && serial == request.value;
      fillAction.value = null;
      loading.value = true;
      error.value = null;
      try {
        final data = await service.getPendingEvaluations(type);
        if (!current()) return;
        textbooks.value = data.textbooks;
        drafts.value = {
          for (final book in data.textbooks)
            book.form: ?drafts.value[book.form],
        };
        teachers.value = data.teachers;
        teacherDrafts.value = {
          for (final teacher in data.teachers)
            teacher.form: ?teacherDrafts.value[teacher.form],
        };
        refreshTime.value = DateTime.now();
        error.value = null;
      } catch (e) {
        if (!current()) return;
        error.value = userErrorMessage(e, l10n);
      }
      if (current()) {
        loading.value = false;
        fillAction.value = teachers.value.isEmpty ? null : fillTeachers;
      }
    }

    useEffect(() {
      load();
      return null;
    }, []);

    Future<void> submit(List<EvaluationSubmitItem> items) async {
      if (submitting.value || loading.value || items.isEmpty) return;
      submitting.value = true;
      fillAction.value = null;
      try {
        await showEvaluationCaptchaDialog(
          context,
          service,
          items,
          load,
          onAccepted: (item) {
            // A failed follow-up read must not offer an accepted form again.
            switch (item) {
              case TeacherSubmitItem(:final teacher):
                teachers.value = teachers.value
                    .where((entry) => entry.form != teacher.form)
                    .toList();
                teacherDrafts.value = {...teacherDrafts.value}
                  ..remove(teacher.form);
              case TextbookSubmitItem(:final textbook):
                textbooks.value = textbooks.value
                    .where((entry) => entry.form != textbook.form)
                    .toList();
                drafts.value = {...drafts.value}..remove(textbook.form);
            }
          },
        );
      } finally {
        if (context.mounted) {
          submitting.value = false;
          if (!loading.value && teachers.value.isNotEmpty) {
            fillAction.value = fillTeachers;
          }
        }
      }
    }

    EvaluationSubmitItem? teacherItem(EvaluationTeacher teacher) {
      final draft = teacherDrafts.value[teacher.form] ?? _emptyDraft;
      final index = draft.selectedComment;
      if (draft.score.isEmpty || index == null) return null;
      final comment = index == defaultComments.length
          ? draft.customComment
          : defaultComments[index];
      if (comment.trim().isEmpty) return null;
      return EvaluationSubmitItem(
        teacher: teacher,
        score: draft.score,
        comment: comment,
      );
    }

    final filled = <EvaluationSubmitItem>[
      for (final teacher in teachers.value) ?teacherItem(teacher),
      for (final textbook in textbooks.value)
        if (drafts.value[textbook.form] case final feedback?
            when feedback.complete)
          TextbookSubmitItem(textbook, feedback),
    ];
    return AppScaffold(
      body: ToolPageWrapper(
        onRefresh: () async {
          if (!submitting.value) await load();
        },
        loading: loading.value,
        error: error.value,
        refreshTime: refreshTime.value,
        hasData: teachers.value.isNotEmpty || textbooks.value.isNotEmpty,
        emptyText: l10n.noEvaluationData,
        slivers: [
          if (teachers.value.isNotEmpty)
            AppSliverList(
              itemCount: teachers.value.length,
              itemBuilder: (context, i) {
                final teacher = teachers.value[i];
                final form = teacher.form;
                final draft = teacherDrafts.value[form] ?? _emptyDraft;
                void update(_TeacherDraft Function(_TeacherDraft) change) {
                  teacherDrafts.value = {
                    ...teacherDrafts.value,
                    form: change(teacherDrafts.value[form] ?? _emptyDraft),
                  };
                }

                return EvaluationTeacherCard(
                  key: ValueKey(form),
                  teacher: teacher,
                  score: draft.score,
                  selectedComment: draft.selectedComment,
                  customComment: draft.customComment,
                  onScoreChanged: (score) => update(
                    (d) => (
                      score: score,
                      selectedComment: d.selectedComment,
                      customComment: d.customComment,
                    ),
                  ),
                  onCommentChanged: (index) => update(
                    (d) => (
                      score: d.score,
                      selectedComment: index,
                      customComment: d.customComment,
                    ),
                  ),
                  onCustomCommentChanged: (text) => update(
                    (d) => (
                      score: d.score,
                      selectedComment: d.selectedComment,
                      customComment: text,
                    ),
                  ),
                  onSubmit: submitting.value
                      ? null
                      : () => submit([?teacherItem(teacher)]),
                );
              },
            ),
          if (textbooks.value.isNotEmpty)
            AppSliverList(
              title: l10n.textbookEvaluation,
              itemCount: textbooks.value.length,
              itemBuilder: (_, index) {
                final textbook = textbooks.value[index];
                final feedback =
                    drafts.value[textbook.form] ?? const TextbookFeedback();
                return _TextbookCard(
                  key: PageStorageKey(textbook.form),
                  textbook: textbook,
                  feedback: feedback,
                  onChanged: (updated) {
                    drafts.value = {...drafts.value, textbook.form: updated};
                  },
                  onSubmit: submitting.value
                      ? null
                      : () => submit([TextbookSubmitItem(textbook, feedback)]),
                );
              },
            ),
        ],
      ),
      bottomNavigationBar:
          !loading.value &&
              error.value == null &&
              (teachers.value.isNotEmpty || textbooks.value.isNotEmpty)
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
                      onPressed: filled.isEmpty || submitting.value
                          ? null
                          : () => submit(filled),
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

class _TextbookCard extends StatelessWidget {
  const _TextbookCard({
    super.key,
    required this.textbook,
    required this.feedback,
    required this.onChanged,
    required this.onSubmit,
  });

  final TextbookEvaluation textbook;
  final TextbookFeedback feedback;
  final ValueChanged<TextbookFeedback> onChanged;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AppExpansionTile(
      title: Text(
        textbook.courseName.isEmpty
            ? l10n.textbookEvaluation
            : textbook.courseName,
      ),
      childrenPadding: const EdgeInsets.all(16),
      children: [
        for (final dimension in TextbookDimension.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DropdownButtonFormField<TextbookRating>(
              key: PageStorageKey(dimension),
              initialValue: feedback.ratings[dimension],
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.textbookDimension(dimension.name),
              ),
              items: [
                for (final rating in TextbookRating.values)
                  DropdownMenuItem(
                    value: rating,
                    child: Text(l10n.textbookRating(rating.name)),
                  ),
              ],
              onChanged: (rating) {
                if (rating == null) return;
                onChanged(
                  TextbookFeedback(
                    ratings: {...feedback.ratings, dimension: rating},
                    suggestion: feedback.suggestion,
                  ),
                );
              },
            ),
          ),
        TextFormField(
          key: const PageStorageKey('suggestion'),
          initialValue: feedback.suggestion,
          minLines: 1,
          maxLines: 3,
          decoration: InputDecoration(labelText: l10n.textbookSuggestion),
          onChanged: (value) => onChanged(
            TextbookFeedback(ratings: feedback.ratings, suggestion: value),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: feedback.complete ? onSubmit : null,
            child: Text(l10n.evalSubmit),
          ),
        ),
      ],
    );
  }
}
