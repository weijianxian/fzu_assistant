import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/evaluation.dart';
import 'package:fzu_assistant/service/api/evaluation_service.dart';

sealed class EvaluationSubmitItem {
  const EvaluationSubmitItem._();
  const factory EvaluationSubmitItem({
    required EvaluationTeacher teacher,
    required String score,
    required String comment,
  }) = TeacherSubmitItem;
  String title(AppLocalizations l10n);
  Future<bool> submit(EvaluationService service, String captcha);
}

class TeacherSubmitItem extends EvaluationSubmitItem {
  final EvaluationTeacher teacher;
  final String score;
  final String comment;

  const TeacherSubmitItem({
    required this.teacher,
    required this.score,
    required this.comment,
  }) : super._();

  @override
  String title(AppLocalizations l10n) =>
      '${teacher.courseName} · ${teacher.teacherName}';
  @override
  Future<bool> submit(EvaluationService service, String captcha) =>
      service.submitEvaluation(teacher.params, score, comment, captcha);
}

class TextbookSubmitItem extends EvaluationSubmitItem {
  const TextbookSubmitItem(this.textbook, this.feedback) : super._();
  final TextbookEvaluation textbook;
  final TextbookFeedback feedback;

  @override
  String title(AppLocalizations l10n) => textbook.courseName.isEmpty
      ? l10n.textbookEvaluation
      : textbook.courseName;
  @override
  Future<bool> submit(EvaluationService service, String captcha) =>
      service.submitTextbookEvaluation(textbook, feedback, captcha);
}

Future<void> showEvaluationCaptchaDialog(
  BuildContext context,
  EvaluationService service,
  List<EvaluationSubmitItem> items,
  VoidCallback onSuccess, {
  ValueChanged<EvaluationSubmitItem>? onAccepted,
}) async {
  var accepted = false;
  var closed = false;
  Completer<void>? pending;

  // The request belongs to the host even if the sheet closes during the POST.
  Future<bool> submit(EvaluationSubmitItem item, String captcha) async {
    final done = Completer<void>();
    pending = done;
    try {
      final ok = await item.submit(service, captcha);
      if (ok && context.mounted) {
        accepted = true;
        onAccepted?.call(item);
      }
      return ok;
    } finally {
      pending = null;
      done.complete();
    }
  }

  await showAppBottomSheet<void>(
    context: context,
    builder: (ctx) => _CaptchaDialogContent(
      service: service,
      items: items,
      isOpen: () => !closed && context.mounted,
      submit: submit,
    ),
  );
  closed = true;
  await pending?.future;
  if (accepted && context.mounted) onSuccess();
}

class _CaptchaDialogContent extends HookWidget {
  final EvaluationService service;
  final List<EvaluationSubmitItem> items;
  final bool Function() isOpen;
  final Future<bool> Function(EvaluationSubmitItem, String) submit;

  const _CaptchaDialogContent({
    required this.service,
    required this.items,
    required this.isOpen,
    required this.submit,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final captchaImage = useState<Uint8List?>(null);
    final captchaInput = useTextEditingController();
    final loadingCaptcha = useState(false);
    final submitting = useState(false);
    final submitError = useState<String?>(null);
    final currentIndex = useState(0);
    final acceptedCount = useRef(0);
    final showSuccess = useState(false);

    bool active() => context.mounted && isOpen();

    Future<void> refreshCaptcha({bool rejected = false}) async {
      if (!active() ||
          loadingCaptcha.value ||
          (submitting.value && !rejected)) {
        return;
      }
      loadingCaptcha.value = true;
      captchaInput.clear();
      captchaImage.value = null;
      submitError.value = rejected ? l10n.evalCaptchaError : null;
      try {
        final image = await service.getEvaluationCaptcha();
        if (!active()) return;
        if (image.isEmpty) throw const FormatException();
        captchaImage.value = image;
      } catch (_) {
        if (active()) submitError.value = l10n.captchaFetchFailed(l10n.captcha);
      } finally {
        if (active()) loadingCaptcha.value = false;
      }
    }

    useEffect(() {
      refreshCaptcha();
      return null;
    }, []);

    Future<void> doSubmit() async {
      if (!active() || submitting.value || captchaImage.value == null) return;
      final captcha = captchaInput.text.trim();
      if (captcha.isEmpty) {
        submitError.value = l10n.evalCaptchaRequired;
        return;
      }
      submitting.value = true;
      submitError.value = null;

      try {
        for (var i = acceptedCount.value; i < items.length; i++) {
          currentIndex.value = i + 1;

          final ok = await submit(items[i], captcha);
          if (!active()) return;

          if (!ok) {
            await refreshCaptcha(rejected: true);
            if (!active()) return;
            submitting.value = false;
            currentIndex.value = 0;
            return;
          }

          acceptedCount.value = i + 1;
          if (i < items.length - 1) {
            await Future.delayed(const Duration(milliseconds: 500));
            if (!active()) return;
          }
        }

        if (!active()) return;
        showSuccess.value = true;
        await Future.delayed(const Duration(milliseconds: 1500));
        if (!context.mounted || !isOpen()) return;
        Navigator.of(context).pop();
        return;
      } catch (e) {
        if (!active()) return;
        submitError.value = l10n.evalSubmitFailed(e.toString());
      }
      if (active()) {
        submitting.value = false;
        currentIndex.value = 0;
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!submitting.value) ...[
            Text(
              items.length == 1
                  ? items.single.title(l10n)
                  : l10n.evaluationCount(items.length),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            if (loadingCaptcha.value) const LinearProgressIndicator(),
            if (captchaImage.value case final image?)
              GestureDetector(
                onTap: refreshCaptcha,
                excludeFromSemantics: true,
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.memory(
                    image,
                    fit: BoxFit.contain,
                    semanticLabel: l10n.captcha,
                    errorBuilder: (_, _, _) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (active() && captchaImage.value == image) {
                          captchaImage.value = null;
                          submitError.value = l10n.captchaFetchFailed(
                            l10n.captcha,
                          );
                        }
                      });
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ),
            Center(
              child: TextButton.icon(
                onPressed: loadingCaptcha.value ? null : refreshCaptcha,
                icon: const Icon(Icons.refresh, size: 16),
                label: Text(l10n.evalRefreshCaptcha),
              ),
            ),
            TextField(
              controller: captchaInput,
              enabled: captchaImage.value != null,
              autofocus: true,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, letterSpacing: 8),
              decoration: InputDecoration(labelText: l10n.captcha),
              onSubmitted: (_) => doSubmit(),
            ),
          ],

          // 提交动画区域
          if (submitting.value && !showSuccess.value) ...[
            // 当前提交的卡片（带左滑动画）
            switch (items[currentIndex.value - 1]) {
              TeacherSubmitItem(:final teacher, :final score) =>
                _AnimatedTeacherCard(
                  key: ValueKey(currentIndex.value),
                  teacher: teacher,
                  score: score,
                ),
              final TextbookSubmitItem item => ListTile(
                leading: const Icon(Icons.menu_book),
                title: Text(item.title(l10n)),
              ),
            },
            const SizedBox(height: 12),
            // 进度条
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: currentIndex.value / items.length,
                      minHeight: 8,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  '${currentIndex.value}/${items.length}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],

          // 成功动画
          if (showSuccess.value) ...[
            const SizedBox(height: 32),
            const SuccessCheckmark(),
            const SizedBox(height: 16),
            Semantics(
              liveRegion: true,
              child: Text(
                l10n.evalSuccess,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],

          // 错误提示
          if (submitError.value != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  submitError.value!,
                  style: TextStyle(
                    color: theme.colorScheme.error,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),

          // 提交按钮
          FilledButton(
            onPressed: submitting.value || captchaImage.value == null
                ? null
                : doSubmit,
            child: submitting.value
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.evalSubmit),
          ),
        ],
      ),
    );
  }
}

/// 带左滑进入动画的教师卡片
class _AnimatedTeacherCard extends StatefulWidget {
  final EvaluationTeacher teacher;
  final String score;

  const _AnimatedTeacherCard({
    super.key,
    required this.teacher,
    required this.score,
  });

  @override
  State<_AnimatedTeacherCard> createState() => _AnimatedTeacherCardState();
}

class _AnimatedTeacherCardState extends State<_AnimatedTeacherCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(1.0, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SlideTransition(
      position: _slideAnimation,
      child: AppSurface(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Text(
                  widget.teacher.teacherName.isNotEmpty
                      ? widget.teacher.teacherName[0]
                      : '?',
                  style: TextStyle(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.teacher.courseName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      widget.teacher.teacherName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  widget.score,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
