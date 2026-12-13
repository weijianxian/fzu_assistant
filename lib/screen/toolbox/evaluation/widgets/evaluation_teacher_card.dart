import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/widget/layout/app_section.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/evaluation.dart';
import 'package:material_ui/material_ui.dart';

const defaultComments = [
  '学识渊博，品德高尚，思学生所思，为学生而为，是传道授业解惑之良师。',
  '爱岗敬业、严谨治学、为人师表。',
  '课堂结构完整，层次清楚，突出重点，突破难点，各环衔接紧密，时间安排合理。',
];

final _scoreFormatter = TextInputFormatter.withFunction((oldValue, newValue) {
  if (newValue.text.isEmpty) return newValue;
  final score = int.tryParse(newValue.text);
  if (score == null) return oldValue;
  final text = score.clamp(0, 100).toString();
  if (text == newValue.text) return newValue;
  return TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );
});

TextEditingController _useDraftController(String text) {
  final controller = useTextEditingController(text: text);
  useEffect(() {
    // Only replace the selection when the page fills the field externally.
    if (controller.text != text) {
      controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
    return null;
  }, [text]);
  return controller;
}

class EvaluationTeacherCard extends HookWidget {
  final EvaluationTeacher teacher;
  final String score;
  final int? selectedComment;
  final String customComment;
  final ValueChanged<String> onScoreChanged;
  final ValueChanged<int?> onCommentChanged;
  final ValueChanged<String> onCustomCommentChanged;
  final VoidCallback? onSubmit;

  const EvaluationTeacherCard({
    super.key,
    required this.teacher,
    required this.score,
    required this.selectedComment,
    required this.customComment,
    required this.onScoreChanged,
    required this.onCommentChanged,
    required this.onCustomCommentChanged,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scoreController = _useDraftController(score);
    final commentController = _useDraftController(customComment);

    final hasComment =
        selectedComment != null &&
        (selectedComment != defaultComments.length ||
            customComment.trim().isNotEmpty);
    final canSubmit = score.isNotEmpty && hasComment;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      teacher.courseName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      teacher.teacherName,
                      style: TextStyle(
                        fontSize: 14,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Semantics(
                  label: '${teacher.courseName} · ${teacher.teacherName}',
                  child: TextField(
                    controller: scoreController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      _scoreFormatter,
                    ],
                    decoration: InputDecoration(labelText: l10n.evalScoreHint),
                    onChanged: onScoreChanged,
                  ),
                ),
              ),
            ],
          ),
          const AppDivider(height: 24, spacing: 24),
          Text(
            l10n.evalSelectComment,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          RadioGroup<int>(
            groupValue: selectedComment,
            onChanged: onCommentChanged,
            child: Column(
              children: [
                ...List.generate(defaultComments.length, (idx) {
                  return RadioListTile<int>(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: idx,
                    title: Text(
                      defaultComments[idx],
                      style: const TextStyle(fontSize: 13),
                    ),
                  );
                }),
                RadioListTile<int>(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: defaultComments.length,
                  title: Text(
                    l10n.evalCustomComment,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          if (selectedComment == defaultComments.length)
            Padding(
              padding: const EdgeInsets.only(left: 48, top: 4),
              child: TextField(
                controller: commentController,
                maxLines: 3,
                decoration: InputDecoration(labelText: l10n.evalCustomHint),
                onChanged: onCustomCommentChanged,
              ),
            ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: canSubmit ? onSubmit : null,
              icon: const Icon(Icons.send, size: 18),
              label: Text(l10n.evalSubmit),
            ),
          ),
        ],
      ),
    );
  }
}
