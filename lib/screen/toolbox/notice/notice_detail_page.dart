import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/hooks/use_async_data.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/notice.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/service/api/notice_detail_service.dart';
import 'package:url_launcher/url_launcher.dart';

class NoticeDetailPage extends HookWidget {
  const NoticeDetailPage({
    super.key,
    required this.notice,
    this.load = NoticeDetailService.fetch,
    this.openLink,
  });

  final NoticeInfo notice;
  final Future<NoticeDetail?> Function(String) load;
  final Future<bool> Function(Uri)? openLink;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final result = useAsyncData(() => load(notice.url));
    final detail = result.data;
    final original = noticeWebLink(notice.url);
    final title = detail?.title ?? '';
    final metadata = [
      notice.department,
      notice.date,
    ].where((s) => s.isNotEmpty);
    final theme = Theme.of(context);

    Future<void> open(Uri uri) async {
      if (openLink == null && NoticeDetailService.isArticle(uri)) {
        await context.pushNamed(
          AppRoutes.webview,
          arguments: WebViewArgs(
            url: uri.toString(),
            title: uri == original ? notice.title : l10n.officeNotice,
            injectCookies: false,
          ),
        );
        return;
      }
      bool opened;
      try {
        opened =
            await (openLink?.call(uri) ??
                launchUrl(uri, mode: LaunchMode.externalApplication));
      } on Exception {
        opened = false;
      }
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.noticeLinkFailed)));
      }
    }

    return AppScaffold(
      appBar: AppBar(title: Text(l10n.officeNotice)),
      body: AppListView(
        padding: const EdgeInsets.all(16),
        children: [
          SelectableText(
            title.isEmpty ? notice.title : title,
            style: theme.textTheme.headlineSmall,
          ),
          if (metadata.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                metadata.join(' · '),
                style: theme.textTheme.bodySmall,
              ),
            ),
          const SizedBox(height: 16),
          if (result.loading)
            const Center(child: CircularProgressIndicator.adaptive())
          else if (result.error != null) ...[
            AppInfoCard(title: Text(l10n.loadingFailed(result.error!))),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: result.refresh,
                child: Text(l10n.retry),
              ),
            ),
          ] else ...[
            if (detail != null) ...[
              for (final paragraph in detail.paragraphs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SelectableText(
                    paragraph,
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
              if (detail.links.isNotEmpty)
                AppSection.list(
                  children: [
                    for (final link in detail.links)
                      ListTile(
                        leading: Icon(
                          link.attachment ? Icons.attach_file : Icons.link,
                        ),
                        title: Text(link.label),
                        trailing: const Icon(Icons.open_in_new),
                        onTap: () => open(link.url),
                      ),
                  ],
                ),
            ],
            if (detail == null || detail.hasMedia)
              AppInfoCard(title: Text(l10n.noticeReadAtSource)),
          ],
        ],
      ),
      bottomNavigationBar: original == null
          ? null
          : AppBottomBar(
              child: TextButton.icon(
                onPressed: () => open(original),
                icon: const Icon(Icons.open_in_new),
                label: Text(l10n.noticeOpenOriginal),
              ),
            ),
    );
  }
}
