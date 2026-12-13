import 'package:fzu_assistant/common/widget/layout/app_scroll_view.dart';
import 'package:fzu_assistant/common/widget/layout/app_section.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/utils/error_message.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/student_info.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/api/user_service.dart';
import 'package:fzu_assistant/service/auth_storage.dart';
import 'package:fzu_assistant/common/widget/layout/app_scaffold.dart';

class ProfilePage extends HookWidget {
  const ProfilePage({super.key, this.showAppBar = true, this.footer});

  final bool showAppBar;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final username = useState<String?>(null);
    final info = useState<StudentInfo?>(null);
    final loading = useState(true);
    final error = useState<String?>(null);
    final auth = useMemoized(() => AuthStorage());
    final userService = useMemoized(() => UserService());
    void handleAvatarTap() {
      final id = ApiClient.instance.userId;
      if (id == null) return;
      context.pushNamed(
        AppRoutes.webview,
        arguments: WebViewArgs(
          url:
              'https://jwcjwxt2.fzu.edu.cn:81/jcxx/xsxx/StudentInformation.aspx?id=$id',
          title: l10n.profileInfo,
          injectCookies: true,
        ),
      );
    }

    useEffect(() {
      auth.loadCredentials().then((creds) {
        if (context.mounted) username.value = creds?.username;
      });
      userService
          .getUserInfo()
          .then((data) {
            if (!context.mounted) return;
            info.value = data;
            loading.value = false;
          })
          .catchError((e) {
            if (!context.mounted) return;
            error.value = userErrorMessage(e, l10n);
            loading.value = false;
          });
      return null;
    }, []);

    final body = loading.value
        ? const Center(child: CircularProgressIndicator())
        : error.value != null
        ? Center(child: Text(l10n.loadingFailed(error.value ?? '')))
        : _buildContent(context, info.value!, username.value, handleAvatarTap);

    if (!showAppBar) {
      if (footer != null && (loading.value || error.value != null)) {
        return AppListView(
          children: [
            SizedBox(height: 200, child: body),
            footer!,
          ],
        );
      }
      return body;
    }
    return AppScaffold(
      appBar: AppBar(title: Text(l10n.profileInfo)),
      body: body,
    );
  }

  Widget _buildContent(
    BuildContext context,
    StudentInfo info,
    String? username,
    VoidCallback onAvatarTap,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return AppListView(
      children: [
        const SizedBox(height: 32),
        Center(
          child: InkWell(
            onTap: onAvatarTap,
            customBorder: const CircleBorder(),
            child: CircleAvatar(
              radius: 48,
              child: Text(
                info.name.isNotEmpty ? info.name[0] : '?',
                semanticsLabel: l10n.profileInfo,
                style: const TextStyle(fontSize: 36),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            info.name,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        if (username != null && username.isNotEmpty)
          Center(
            child: Text(
              username,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(height: 24),
        AppSection.list(
          children: [
            _infoRow(l10n.college, info.college),
            _infoRow(l10n.major, info.major),
            _infoRow(l10n.grade, info.grade),
          ],
        ),
        ?footer,
      ],
    );
  }

  Widget _infoRow(String label, String value) => ListTile(
    title: Text(label),
    subtitle: Text(value.isNotEmpty ? value : '-'),
  );
}
