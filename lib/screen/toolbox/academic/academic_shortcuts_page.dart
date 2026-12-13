import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/router/app_routes.dart';

typedef AcademicShortcut = (String, String);

const _specialSelectionPath = 'glxk/bxk/bxk_cszt.aspx';

extension AcademicShortcutNavigation on AcademicShortcut {
  RouteSettings get destination => switch ($2) {
    'glbm/lecture/jxjt_cszt.aspx' => const RouteSettings(
      name: AppRoutes.lectures,
    ),
    _specialSelectionPath => RouteSettings(
      name: AppRoutes.webview,
      arguments: WebViewArgs(
        url: 'https://jwcjwxt2.fzu.edu.cn:81/student/$_specialSelectionPath',
        title: $1,
      ),
    ),
    _ => RouteSettings(
      name: AppRoutes.academicReadable,
      arguments: AcademicReadableArgs(path: $2, title: $1),
    ),
  };
}

List<(String, List<AcademicShortcut>)> academicShortcutSections(
  AppLocalizations l10n,
) => [
  (
    l10n.courseSelection,
    [
      (l10n.evalTabXqxk, 'glxk/xqxk/xqxk_cszt.aspx'),
      (l10n.campusElectiveSelection, 'glxk/xxk/xxk_cszt.aspx'),
      (l10n.retakeSelection, 'glxk/cxxk/cxxk_cszt.aspx'),
      (l10n.minorSelection, 'glxk/erzyxk/erzyxk_cszt.aspx'),
      (l10n.specialSupplementarySelection, _specialSelectionPath),
    ],
  ),
  (
    l10n.academicApplications,
    [
      (l10n.majorTransferApplication, 'glsq/zzysq/zzyapplication.aspx'),
      (l10n.examDeferralApplication, 'glsq/hksq/hkapplication.aspx'),
      (l10n.courseExemptionApplication, 'glsq/mxsq/mxapplication.aspx'),
      (l10n.minorApplication, 'glsq/fxsq/fxapplication.aspx'),
      (l10n.classroomApplication, 'glsq/jssq/classroomapplication.aspx'),
      (l10n.creditRecognition, 'glsq/xftd/xftd_cszt.aspx'),
      (l10n.majorAllocation, 'glsq/majordistribution/major_cszt.aspx'),
      (l10n.electiveCreditConversion, 'glsq/xxzcy/xxzcy_cszt.aspx'),
    ],
  ),
  (
    l10n.studentCardServices,
    [
      (l10n.replaceStudentCard, 'xszfk/xsz_bk.aspx'),
      (l10n.replaceSupplementaryCard, 'xszfk/xsz_bfk.aspx'),
      (l10n.changeTravelRoute, 'xszfk/xsz_gg.aspx'),
    ],
  ),
  (
    l10n.campusInfo,
    [
      (l10n.graduationProject, 'bylw/bylw_list.aspx'),
      (l10n.jiaxiLectures, 'glbm/lecture/jxjt_cszt.aspx'),
    ],
  ),
];

class AcademicShortcutsPage extends HookWidget {
  const AcademicShortcutsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final sections = academicShortcutSections(l10n);
    return AppScaffold(
      appBar: AppBar(title: Text(l10n.academicShortcuts)),
      body: ToolPageWrapper(
        loading: false,
        emptyText: l10n.noData,
        onRefresh: () async {},
        slivers: [
          for (final section in sections)
            Section.sliver(
              title: section.$1,
              child: MasonrySliverGrid.grouped(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                childCount: section.$2.length,
                itemBuilder: (context, index) {
                  final entry = section.$2[index];
                  final destination = entry.destination;
                  return ListTile(
                    title: Text(entry.$1),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.pushNamed(
                      destination.name!,
                      arguments: destination.arguments,
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
