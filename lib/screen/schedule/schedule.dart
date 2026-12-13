import 'package:material_ui/material_ui.dart';
import 'package:fzu_assistant/service/custom_course_store.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/utils/context_ext.dart';
import 'package:fzu_assistant/common/utils/error_message.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/course.dart';
import 'package:fzu_assistant/model/exam_room.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/schedule/widgets/schedule_grid.dart';
import 'package:fzu_assistant/screen/schedule/widgets/floating_schedule_controls.dart';
import 'package:fzu_assistant/service/api/academic_service.dart';
import 'package:fzu_assistant/service/api/course_service.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';
import 'package:fzu_assistant/service/widget_sync_service.dart';
import 'package:fzu_assistant/common/widgets.dart';

class SchedulePage extends HookWidget {
  final ValueNotifier<int>? jumpToWeekTrigger;

  const SchedulePage({super.key, this.jumpToWeekTrigger});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsProvider.of(context);
    final account = useMemoized(() => ApiClient.instance.studentId);
    final l10n = AppLocalizations.of(context)!;
    final customStore = CustomCourseStore.instance;
    useValueListenable(customStore);
    final courses = useState<List<Course>>([]);
    final examRooms = useState<List<ExamRoomInfo>>([]);
    final displayWeek = useState<int>(1);
    final loading = useState(true);
    final error = useState<String?>(null);
    final service = useMemoized(() => CourseService());
    final academic = useMemoized(() => AcademicService());
    final currentLoadedTerm = useState<String?>(null);
    final openingWeek = useState<int?>(null);
    final pageController = usePageController(
      initialPage: (openingWeek.value ?? 1) - 1,
      keys: [openingWeek.value, currentLoadedTerm.value],
    );
    final firstMonday = useState<DateTime?>(null);
    final currentWeek = useState<int>(1);
    final currentTerm = useState<String>('');
    final refreshSerial = useRef(0);

    Future<void> refresh(
      String term, {
      bool useCache = true,
      bool refreshCached = false,
    }) async {
      refreshSerial.value += 1;
      final serial = refreshSerial.value;
      bool isLatest() =>
          context.mounted &&
          account == ApiClient.instance.studentId &&
          serial == refreshSerial.value;

      error.value = null;
      loading.value = true;
      try {
        final schedule = await academic.getSchedule(
          service,
          term,
          useCache: useCache,
          west2AdjustmentsEnabled: settings.useWest2Adjustments,
        );
        if (!isLatest()) return;
        // 手选学期已有课表时，即使校历缺失或暂时无法补齐，也能先查看课程。
        courses.value = schedule.courses;
        examRooms.value = schedule.exams;
        currentLoadedTerm.value = term;
        if (!schedule.fromCache && service.cachedTerms.isNotEmpty) {
          settings.termsKey.value = service.cachedTerms;
        }

        final fm = await service.getFirstMondayForTerm(term);
        if (!isLatest()) return;
        firstMonday.value = fm;
        final week = fm == null ? 1 : CourseService.getWeekFromFirstMonday(fm);
        currentWeek.value = week;
        if (openingWeek.value == null) {
          openingWeek.value = week;
          displayWeek.value = week;
        }

        if (refreshCached &&
            schedule.fromCache &&
            ApiClient.instance.studentId != null &&
            !ApiClient.instance.usingCachedSession.value) {
          await refresh(term, useCache: false);
        }
      } catch (e) {
        if (!isLatest()) return;
        error.value = userErrorMessage(e, l10n);
      } finally {
        if (isLatest()) loading.value = false;
      }
    }

    Future<void> initialize() async {
      final selected = settings.selectedSemesterKey.value;
      if (selected.isNotEmpty) {
        await refresh(selected, refreshCached: true);
        return;
      }
      final serial = ++refreshSerial.value;
      bool isLatest() =>
          context.mounted &&
          account == ApiClient.instance.studentId &&
          serial == refreshSerial.value;
      error.value = null;
      loading.value = true;
      try {
        final cal = await academic.loadOrFetchCalendar();
        if (!isLatest()) return;
        currentTerm.value = AcademicService.getCurrentTermFromCalendar(cal);
        if (currentTerm.value.isEmpty) {
          error.value = l10n.unknownSemester;
          return;
        }
        await refresh(currentTerm.value, refreshCached: true);
      } catch (e) {
        if (isLatest()) error.value = userErrorMessage(e, l10n);
      } finally {
        if (isLatest()) loading.value = false;
      }
    }

    useEffect(() {
      initialize();
      return null;
    }, []);

    // 后台同步提交缓存后，刷新当前学期的课表。
    useEffect(() {
      void onWidgetCacheUpdated() {
        final selected = settings.selectedSemesterKey.value;
        final target = selected.isNotEmpty ? selected : currentTerm.value;
        if (target.isNotEmpty) refresh(target);
      }

      WidgetSyncService.cacheUpdates.addListener(onWidgetCacheUpdated);
      return () =>
          WidgetSyncService.cacheUpdates.removeListener(onWidgetCacheUpdated);
    }, []);

    // 监听学期切换
    useEffect(() {
      void onSemesterChanged() {
        if (account != ApiClient.instance.studentId) return;
        final selected = settings.selectedSemesterKey.value;
        // 确定目标学期：手动选的 或 自动取当前学期
        final target = selected.isNotEmpty ? selected : currentTerm.value;
        if (target == currentLoadedTerm.value) return;

        courses.value = [];
        examRooms.value = [];
        firstMonday.value = null;
        currentWeek.value = 1;
        currentLoadedTerm.value = null;
        displayWeek.value = 1;
        openingWeek.value = null;
        if (target.isEmpty) {
          initialize();
        } else {
          refresh(target, refreshCached: true);
        }
      }

      settings.selectedSemesterKey.addListener(onSemesterChanged);
      return () =>
          settings.selectedSemesterKey.removeListener(onSemesterChanged);
    }, []);

    // 监听调课数据来源切换
    useEffect(() {
      void onSourceChanged() {
        final selected = settings.selectedSemesterKey.value;
        final target = selected.isNotEmpty ? selected : currentTerm.value;
        if (target.isNotEmpty) refresh(target);
      }

      settings.west2AdjustmentsAccess.addListener(onSourceChanged);
      return () =>
          settings.west2AdjustmentsAccess.removeListener(onSourceChanged);
    }, []);

    // 监听底部 tab 再次点击 → 跳转本周
    final trigger = jumpToWeekTrigger;
    useEffect(() {
      if (trigger == null) return null;
      void onTrigger() {
        if (pageController.hasClients && currentWeek.value > 0) {
          pageController.animateToPage(
            currentWeek.value - 1,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          );
        }
      }

      trigger.addListener(onTrigger);
      return () => trigger.removeListener(onTrigger);
    }, [trigger, pageController]);

    final displayTerm =
        currentLoadedTerm.value ??
        (settings.selectedSemesterKey.value.isNotEmpty
            ? settings.selectedSemesterKey.value
            : currentTerm.value);
    final custom = customStore.coursesForTerm(
      ApiClient.instance.studentId ?? '',
      displayTerm,
    );
    final pc = courses.value.isNotEmpty || custom.isNotEmpty
        ? pageController
        : null;
    final isLandscape = context.isLandscape;
    void addCustomCourse() => context.pushNamed(
      AppRoutes.customCourseEdit,
      arguments: CustomCourseEditArgs(term: displayTerm),
    );
    Future<void> refreshActiveTerm() async {
      final selected = settings.selectedSemesterKey.value;
      final target = selected.isNotEmpty ? selected : currentTerm.value;
      if (target.isEmpty) {
        await initialize();
        return;
      }
      await refresh(target, useCache: false);
    }

    final body = _ScheduleBody(
      term: displayTerm,
      loading: loading.value,
      error: error.value,
      courses: [...courses.value, ...custom],
      examRooms: examRooms.value,
      pageController: pc,
      displayWeek: displayWeek,
      firstMonday: firstMonday.value,
      onRefresh: refreshActiveTerm,
    );

    return AppScaffold(
      bottomNavigationBar: error.value != null && pc != null
          ? AppBottomBar(
              child: ListTile(
                leading: const Icon(Icons.error_outline),
                title: Text(l10n.scheduleRefreshFailed),
                trailing: TextButton(
                  onPressed: refreshActiveTerm,
                  child: Text(l10n.retry),
                ),
              ),
            )
          : null,
      appBar: isLandscape
          ? null
          : AppBar(
              automaticallyImplyLeading: false,
              leading: Padding(
                padding: const EdgeInsets.all(4),
                child: Hero(
                  tag: 'app-icon',
                  child: Image.asset(
                    'assets/icon/icon.png',
                    width: 40,
                    height: 40,
                  ),
                ),
              ),
              title: Text(l10n.weekN(displayWeek.value)),
              actions: [
                IconButton(
                  icon: const Icon(Icons.add),
                  tooltip: l10n.customCourseAdd,
                  onPressed: addCustomCourse,
                ),
                IconButton(
                  icon: const Icon(Icons.settings_outlined),
                  tooltip: l10n.homeSettings,
                  onPressed: () => context.pushNamed(AppRoutes.homeSettings),
                ),
              ],
            ),
      body: isLandscape
          ? ColoredBox(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: ClipRect(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    body,
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: FloatingScheduleControls(
                        onAdd: addCustomCourse,
                        onSettings: () =>
                            context.pushNamed(AppRoutes.homeSettings),
                        onPrevious: pc != null && displayWeek.value > 1
                            ? () => pc.previousPage(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                              )
                            : null,
                        onNext:
                            pc != null &&
                                displayWeek.value <
                                    CourseService.totalScheduleWeeks
                            ? () => pc.nextPage(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : body,
    );
  }
}

class _ScheduleBody extends StatelessWidget {
  final String term;
  final bool loading;
  final String? error;
  final List<Course> courses;
  final List<ExamRoomInfo> examRooms;
  final PageController? pageController;
  final ValueNotifier<int> displayWeek;
  final DateTime? firstMonday;
  final Future<void> Function() onRefresh;

  const _ScheduleBody({
    required this.term,
    required this.loading,
    required this.error,
    required this.courses,
    required this.examRooms,
    required this.pageController,
    required this.displayWeek,
    required this.firstMonday,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (pageController == null) {
      if (loading) return const Center(child: CircularProgressIndicator());
      final l10n = AppLocalizations.of(context)!;
      if (error == null && ApiClient.instance.usingCachedSession.value) {
        return Center(child: Text(l10n.noScheduleData));
      }
      return AppRefreshPrompt(
        message: error == null
            ? l10n.noScheduleData
            : l10n.loadingFailed(error!),
        actionLabel: error == null ? l10n.refresh : l10n.retry,
        onRefresh: onRefresh,
      );
    }

    return PageView.builder(
      // 加载完成后更换控制器时，初始周次不能沿用临时第一页的位置。
      key: ObjectKey(pageController),
      controller: pageController,
      physics: const BouncingScrollPhysics(),
      itemCount: CourseService.totalScheduleWeeks,
      onPageChanged: (i) => displayWeek.value = i + 1,
      itemBuilder: (context, i) => ScheduleGrid(
        term: term,
        courses: courses,
        examRooms: examRooms,
        week: i + 1,
        firstMonday: firstMonday,
        onRefresh: onRefresh,
      ),
    );
  }
}
