import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/academic_change.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/service/academic_changes_service.dart';
import 'package:fzu_assistant/service/api/api_client.dart';

int _useUnreadCount([AcademicChangeCategory? category]) {
  final service = AcademicChangesService.instance;
  final account = ApiClient.instance.studentId;
  useListenable(service);
  useEffect(() {
    if (account != null) {
      unawaited(service.load(account).catchError((Object _) {}));
    }
    return null;
  }, [account]);
  return service.unreadCount(account, category: category);
}

class AcademicChangeBadge extends HookWidget {
  const AcademicChangeBadge({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final count = _useUnreadCount();
    if (count == 0) return child;
    return Center(
      child: Badge(
        label: Text(
          '$count',
          semanticsLabel: AppLocalizations.of(context)!
              .academicChangeCount(count),
        ),
        child: child,
      ),
    );
  }
}

class AcademicChangeNotice extends HookWidget {
  const AcademicChangeNotice({super.key, required this.exams});
  final bool exams;

  @override
  Widget build(BuildContext context) {
    final count = _useUnreadCount(
      exams ? AcademicChangeCategory.exam : AcademicChangeCategory.grade,
    );
    if (count == 0) return const SizedBox.shrink();
    return ListTile(
      leading: const Icon(Icons.notifications_active_outlined),
      title: Text(AppLocalizations.of(context)!.academicChangeCount(count)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.pushNamed(AppRoutes.academicChanges),
    );
  }
}
