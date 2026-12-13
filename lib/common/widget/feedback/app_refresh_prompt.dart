import 'package:material_ui/material_ui.dart';
import 'package:fzu_assistant/common/widget/layout/app_scroll_view.dart';

/// 无内容时同时支持下拉刷新和按钮操作，长提示随页面滚动。
class AppRefreshPrompt extends StatelessWidget {
  const AppRefreshPrompt({
    super.key,
    required this.message,
    required this.actionLabel,
    required this.onRefresh,
    this.controller,
  });

  final String message;
  final String actionLabel;
  final Future<void> Function() onRefresh;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRefresh,
    child: AppCustomScrollView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton.tonalIcon(
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh),
                  label: Text(actionLabel),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
