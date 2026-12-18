import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/guest/widgets/login_form.dart';
import 'package:fzu_assistant/screen/guest/widgets/login_mascot.dart';
import 'package:fzu_assistant/screen/settings/widgets/platform_settings_section.dart';
import 'package:fzu_assistant/screen/settings/theme/theme_section.dart'
    show themeName;
import 'package:fzu_assistant/service/app_themes.dart';
import 'package:fzu_assistant/service/course_reminder_service.dart';
import 'package:fzu_assistant/service/first_launch_service.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';
import 'package:fzu_assistant/service/windows_background_service.dart';

/// First-run guide. It uses the same preferences and native permission paths
/// as the settings pages; it never requests a permission just by appearing.
class WelcomePage extends StatefulWidget {
  const WelcomePage({
    super.key,
    required this.destination,
    this.firstLaunch,
    this.reminder,
    this.background,
  });

  final String destination;
  final FirstLaunchService? firstLaunch;
  final CourseReminderService? reminder;
  final WindowsBackgroundService? background;

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance;
  final ScrollController _scroll = ScrollController();
  final GlobalKey _mascotKey = GlobalKey();
  final FocusNode _passwordFocus = FocusNode();
  final ValueNotifier<Offset> _eyeOffset = ValueNotifier(Offset.zero);
  Timer? _blinkTimer;
  bool _blinking = false;
  late final CourseReminderService _reminder =
      widget.reminder ?? CourseReminderService.instance;
  late final WindowsBackgroundService _background =
      widget.background ?? WindowsBackgroundService.instance;
  int _step = 0;
  bool _busy = false;
  bool _failed = false;
  bool _permissionRequired = false;

  bool get _android => CourseReminderService.androidSupported;
  bool get _windows => WindowsBackgroundService.supported;
  bool get _hasPlatformStep => _android || _windows;
  int get _steps => _hasPlatformStep ? 5 : 4;
  int get _loginStep => _steps - 1;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..forward();
    if (_windows) unawaited(_background.initialize());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_windows) return;
    final l10n = AppLocalizations.of(context)!;
    _background.updateLabels(
      WindowsBackgroundLabels(
        appName: l10n.appName,
        showWindow: l10n.windowsBackgroundRestore,
        exit: l10n.windowsBackgroundExit,
      ),
    );
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
      _permissionRequired = false;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finish() => _run(() async {
    final settings = AppSettingsProvider.of(context);
    if (_android && settings.courseReminderEnabled.value) {
      final permissions = await _reminder.permissions();
      if (permissions['notifications'] != true ||
          permissions['exact'] != true) {
        _permissionRequired = true;
        throw StateError('Reminder permissions changed');
      }
    }
    await (widget.firstLaunch ?? FirstLaunchService()).complete(settings);
    if (mounted) _changeStep(_loginStep);
  });

  void _blinkMascot() {
    _blinkTimer?.cancel();
    setState(() => _blinking = true);
    _blinkTimer = Timer(const Duration(milliseconds: 200), () {
      if (mounted) setState(() => _blinking = false);
    });
  }

  void _trackMouse(PointerHoverEvent event) {
    final box = _mascotKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final center = box.localToGlobal(box.size.center(Offset.zero));
    final delta = event.position - center;
    final next = Offset(
      (delta.dx / 45).clamp(-7.0, 7.0),
      (delta.dy / 45).clamp(-7.0, 7.0),
    );
    if ((_eyeOffset.value - next).distanceSquared > 0.01) {
      _eyeOffset.value = next;
    }
  }

  void _back() {
    if (_busy || _step == 0) return;
    _changeStep(_step - 1);
  }

  void _changeStep(int step) {
    setState(() {
      _step = step;
      _failed = false;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  void dispose() {
    _entrance.dispose();
    _scroll.dispose();
    _blinkTimer?.cancel();
    _passwordFocus.dispose();
    _eyeOffset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final settings = AppSettingsProvider.of(context);
    final scheme = Theme.of(context).colorScheme;
    final title = switch (_step) {
      0 => l10n.welcomeTitle,
      1 => l10n.welcomeThemeTitle,
      2 => l10n.welcomePreferencesTitle,
      _ when _step == _loginStep => l10n.welcomeLoginTitle,
      _ => l10n.welcomePlatformTitle,
    };
    final description = switch (_step) {
      0 => l10n.welcomeDescription,
      1 => l10n.welcomeThemeDescription,
      2 => l10n.welcomePreferencesDescription,
      _ when _step == _loginStep =>
        widget.destination == AppRoutes.home
            ? l10n.welcomeSignedInDescription
            : l10n.welcomeLoginDescription,
      _ =>
        _android
            ? l10n.welcomeAndroidDescription
            : l10n.welcomeWindowsDescription,
    };
    final wide = MediaQuery.sizeOf(context).width >= (_windows ? 720 : 840);
    final phoneLandscape =
        !_windows &&
        MediaQuery.orientationOf(context) == Orientation.landscape &&
        MediaQuery.sizeOf(context).shortestSide < 600;
    final guide = AppListView(
      controller: _scroll,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(24, phoneLandscape ? 8 : 24, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Image.asset('assets/icon/icon.png', width: 64, height: 64),
              const SizedBox(height: 20),
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(
                description,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              LinearProgressIndicator(
                value: (_step + 1) / _steps,
                minHeight: 4,
              ),
            ],
          ),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: KeyedSubtree(
            key: ValueKey(_step),
            child: switch (_step) {
              0 => _features(l10n),
              1 => _theme(l10n, settings),
              2 => _preferences(l10n, settings),
              _ when _step == _loginStep => _login(l10n),
              _ => _platform(l10n, settings),
            },
          ),
        ),
      ],
    );
    final actions = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_failed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _permissionRequired
                    ? l10n.reminderPermissionsRequired
                    : l10n.welcomeSaveFailed,
                style: TextStyle(color: scheme.error),
              ),
            ),
          OverflowBar(
            alignment: MainAxisAlignment.end,
            spacing: 8,
            overflowSpacing: 8,
            children: [
              if (_step > 0)
                TextButton(
                  onPressed: _busy ? null : _back,
                  child: Text(l10n.welcomeBack),
                ),
              if (_step != _loginStep || widget.destination == AppRoutes.home)
                FilledButton(
                  key: const Key('welcome-continue'),
                  onPressed: _busy
                      ? null
                      : _step == _loginStep
                      ? () => context.replaceAllNamed(widget.destination)
                      : _step == _loginStep - 1
                      ? _finish
                      : () => _changeStep(_step + 1),
                  child: Text(
                    _step == _loginStep ? l10n.welcomeFinish : l10n.welcomeNext,
                  ),
                ),
            ],
          ),
        ],
      ),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: MouseRegion(
        onHover: wide ? _trackMouse : null,
        onExit: (_) => _eyeOffset.value = Offset.zero,
        child: AppScaffold(
          body: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 1200 : 600),
              child: FadeTransition(
                opacity: CurvedAnimation(
                  parent: _entrance,
                  curve: Curves.easeOut,
                ),
                child: SlideTransition(
                  position:
                      Tween(
                        begin: const Offset(0, 0.025),
                        end: Offset.zero,
                      ).animate(
                        CurvedAnimation(
                          parent: _entrance,
                          curve: Curves.easeOut,
                        ),
                      ),
                  child: wide
                      ? Row(
                          children: [
                            Expanded(
                              child: Center(
                                child: Semantics(
                                  button: true,
                                  label: l10n.welcomeMascotBlink,
                                  child: InkWell(
                                    key: const Key('welcome-mascot'),
                                    customBorder: const CircleBorder(),
                                    mouseCursor: SystemMouseCursors.click,
                                    onTap: _blinkMascot,
                                    child: SizedBox(
                                      key: _mascotKey,
                                      width: 240,
                                      height: 240,
                                      child: ListenableBuilder(
                                        listenable: _passwordFocus,
                                        builder: (context, _) =>
                                            ValueListenableBuilder<Offset>(
                                              valueListenable: _eyeOffset,
                                              builder: (context, offset, _) =>
                                                  LoginMascot(
                                                    eyesClosed:
                                                        _blinking ||
                                                        _passwordFocus.hasFocus,
                                                    eyeOffset: offset,
                                                  ),
                                            ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(
                              height: 240,
                              child: AppVerticalDivider(),
                            ),
                            Expanded(child: guide),
                          ],
                        )
                      : guide,
                ),
              ),
            ),
          ),
          bottomNavigationBar: AppBottomBar(
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? 1200 : 600),
                child: wide
                    ? Row(
                        children: [
                          const Expanded(child: SizedBox.shrink()),
                          const SizedBox(width: 1),
                          Expanded(child: actions),
                        ],
                      )
                    : actions,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _features(AppLocalizations l10n) => SettingsSection.list(
    children: [
      ListTile(
        leading: const Icon(Icons.calendar_view_week_outlined),
        title: Text(l10n.navSchedule),
        subtitle: Text(l10n.welcomeSchedule),
      ),
      ListTile(
        leading: const Icon(Icons.grid_view_outlined),
        title: Text(l10n.navToolbox),
        subtitle: Text(l10n.welcomeToolbox),
      ),
      ListTile(
        leading: const Icon(Icons.qr_code_2_outlined),
        title: Text(l10n.campusCode),
        subtitle: Text(l10n.welcomeCampusCode),
      ),
    ],
  );

  Widget _theme(AppLocalizations l10n, AppSettings settings) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SettingsSection.list(
        title: l10n.themeColor,
        children: [
          ListenableBuilder(
            listenable: Listenable.merge([
              settings.themeKey,
              settings.activeCustomTheme,
            ]),
            builder: (context, _) {
              final selected = settings.activeCustomTheme.value == null
                  ? settings.themeKey.value
                  : null;
              final dynamicColor = AppSettings.systemColorScheme(
                Theme.of(context).brightness,
              )?.primary;
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (AppSettings.dynamicColorSupported)
                      ChoiceChip(
                        key: const Key('welcome-theme-dynamic'),
                        avatar: CircleAvatar(
                          radius: 10,
                          backgroundColor:
                              dynamicColor ??
                              Theme.of(context).colorScheme.primary,
                        ),
                        label: Text(themeName('dynamic', l10n)),
                        selected: selected == 'dynamic',
                        onSelected: (_) =>
                            settings.selectPresetTheme('dynamic'),
                      ),
                    for (final theme in appThemes)
                      ChoiceChip(
                        key: Key('welcome-theme-${theme.key}'),
                        avatar: CircleAvatar(
                          radius: 10,
                          backgroundColor: theme.color,
                        ),
                        label: Text(themeName(theme.key, l10n)),
                        selected: selected == theme.key,
                        onSelected: (_) =>
                            settings.selectPresetTheme(theme.key),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      SettingsSection.list(
        children: [
          ValueListenableBuilder<String>(
            valueListenable: settings.themeModeKey,
            builder: (context, mode, _) => SettingsChoiceTile<String>(
              leading: const Icon(Icons.brightness_6_outlined),
              title: l10n.appearance,
              value: mode,
              choices: [
                SettingsChoice(value: 'system', label: l10n.followSystem),
                SettingsChoice(value: 'light', label: l10n.light),
                SettingsChoice(value: 'dark', label: l10n.dark),
              ],
              onChanged: (value) => settings.themeModeKey.value = value,
            ),
          ),
          ValueListenableBuilder<InterfaceStyle>(
            valueListenable: settings.interfaceStyle,
            builder: (context, style, _) => SettingsChoiceTile<InterfaceStyle>(
              leading: const Icon(Icons.auto_awesome_outlined),
              title: l10n.interfaceStyle,
              value: style,
              choices: [
                SettingsChoice(
                  value: InterfaceStyle.classic,
                  label: l10n.interfaceStyleClassic,
                ),
                SettingsChoice(
                  value: InterfaceStyle.cards,
                  label: l10n.interfaceStyleCards,
                ),
                SettingsChoice(
                  value: InterfaceStyle.continuousCards,
                  label: l10n.interfaceStyleContinuousCards,
                ),
              ],
              onChanged: (value) => settings.interfaceStyle.value = value,
            ),
          ),
        ],
      ),
    ],
  );

  Widget _preferences(AppLocalizations l10n, AppSettings settings) =>
      SettingsSection.list(
        children: [
          SettingSwitchTile(
            notifier: settings.showExamOnSchedule,
            title: Text(l10n.showExamOnSchedule),
            subtitle: Text(l10n.showExamOnScheduleDescription),
          ),
          SettingSwitchTile(
            notifier: settings.showNonCurrentWeekCourses,
            title: Text(l10n.showNonCurrentWeekCourses),
            subtitle: Text(l10n.showNonCurrentWeekCoursesDescription),
          ),
          SettingSwitchTile(
            notifier: settings.autoAdjustCourse,
            title: Text(l10n.autoAdjustCourse),
            subtitle: Text(l10n.autoAdjustCourseDescription),
          ),
          SettingSwitchTile(
            notifier: settings.siteInjectionEnabled,
            title: Text(l10n.siteInjection),
            subtitle: Text(l10n.siteInjectionDescription),
          ),
        ],
      );

  Widget _login(AppLocalizations l10n) => widget.destination == AppRoutes.home
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: LoginForm(
            passwordFocusNode: _passwordFocus,
            onAuthenticated: () => context.replaceAllNamed(AppRoutes.home),
          ),
        );

  Widget _platform(AppLocalizations l10n, AppSettings settings) {
    if (_windows) {
      return ListenableBuilder(
        listenable: _background,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppInfoCard(title: Text(l10n.windowsBackgroundHelp)),
            SettingsSection.list(
              children: [
                SettingSwitchTile.controlled(
                  title: Text(l10n.windowsBackgroundCloseToTray),
                  subtitle: Text(
                    _background.failed
                        ? l10n.windowsBackgroundFailed
                        : _background.enabled && _background.trayReady
                        ? l10n.windowsBackgroundReady
                        : l10n.windowsBackgroundDisabled,
                  ),
                  secondary: const Icon(Icons.desktop_windows_outlined),
                  value: _background.enabled,
                  onChanged:
                      !_background.initialized || _background.busy || _busy
                      ? null
                      : (value) => _run(() async {
                          if (!await _background.setEnabled(value)) {
                            throw StateError('Tray unavailable');
                          }
                        }),
                ),
                ChevronListTile(
                  leading: const Icon(Icons.notifications_active_outlined),
                  title: Text(l10n.courseReminderSettings),
                  subtitle: Text(l10n.courseReminderSettingsSubtitle),
                  onTap: () =>
                      context.pushNamed(AppRoutes.windowsNotifications),
                ),
                ChevronListTile(
                  leading: const Icon(Icons.timelapse),
                  title: Text(l10n.courseLiveUpdates),
                  subtitle: Text(l10n.courseLiveUpdatesSubtitle),
                  onTap: () =>
                      context.pushNamed(AppRoutes.windowsCourseLiveUpdates),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return const PlatformSettingsSection();
  }
}
