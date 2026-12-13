import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/router/app_router.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/guest/login.dart';
import 'package:fzu_assistant/screen/guest/widgets/login_form.dart';
import 'package:fzu_assistant/screen/my/account_management_page.dart';
import 'package:fzu_assistant/service/account_cache.dart';
import 'package:fzu_assistant/service/account_service.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CaptchaClient extends Fake implements ApiClient {
  @override
  final dio = Dio();
  bool _firstRequest = true;

  @override
  Future<(Uint8List, int?)> getCaptchaWithSolution() async {
    if (_firstRequest) {
      _firstRequest = false;
      throw StateError('offline');
    }
    return (File('test/fixtures/captcha/c1.gif').readAsBytesSync(), 107);
  }
}

class _Accounts extends AccountService {
  _Accounts() : super(createLoginClient: _CaptchaClient.new);

  bool signedIn = true;
  int logoutCalls = 0;
  final saved = ['20230001', '20230002'];
  final switches = <String>[];
  Completer<bool>? switching;

  @override
  Future<List<String>> savedAccounts() async => List.of(saved);

  @override
  Future<bool> switchTo(String username) async {
    switches.add(username);
    return await (switching?.future ?? Future.value(true));
  }

  @override
  Future<void> removeAccount(String username) async {
    saved.remove(username);
  }

  @override
  Future<AccountStatus> loadStatus() async =>
      (academicAccount: '20230001', ssoSignedIn: signedIn);
  @override
  Future<void> logoutSso() async {
    logoutCalls++;
    signedIn = false;
  }
}

void main() {
  late _Accounts service;
  late AppSettings settings;
  late GlobalKey<NavigatorState> root;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({
      'fzu_username': '20230001',
      'fzu_password': 'test-password',
    });
    SharedPreferences.setMockInitialValues({
      AccountCache('20230002').semester: '202602',
    });
    settings = AppSettings();
    await settings.load();
    addTearDown(settings.dispose);
    root = GlobalKey<NavigatorState>();
    service = _Accounts();
  });

  Future<void> showAccounts(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    bool nested = false,
    bool login = false,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final page = login
        ? LoginPage(service: service)
        : AccountManagementPage(service: service);
    await tester.pumpWidget(
      AppSettingsProvider(
        settings: settings,
        child: MaterialApp(
          navigatorKey: root,
          theme: settings.lightTheme,
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: textScale,
            maxScaleFactor: textScale,
            child: child!,
          ),
          home: nested
              ? Navigator(
                  onGenerateRoute: (_) =>
                      MaterialPageRoute(builder: (_) => page),
                )
              : page,
          routes: {AppRoutes.home: (_) => const Text('new home')},
          onGenerateRoute: AppRouter.onGenerateRoute,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('添加账号使用空白表单，返回后保留当前账号', (tester) async {
    await showAccounts(tester);
    expect(find.text('20230001'), findsOneWidget);
    expect(find.byTooltip('移除账号 20230002'), findsOneWidget);
    await tester.tap(find.text('添加账号'));
    await tester.pumpAndSettle();
    expect(tester.widget<LoginForm>(find.byType(LoginForm)).adding, isTrue);
    final fields = tester.widgetList<TextField>(find.byType(TextField));
    expect(fields.take(2).map((field) => field.controller!.text), ['', '']);
    expect(fields.first.readOnly, isFalse);
    expect(find.text('已保存的账号'), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('20230001'), findsOneWidget);
    expect(service.switches, isEmpty);
  });

  testWidgets('取消移除和确认移除均不会触发切换', (tester) async {
    await showAccounts(tester);
    await tester.tap(find.byTooltip('移除账号 20230002'));
    await tester.pumpAndSettle();
    expect(find.textContaining('移除 20230002'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.text('20230002'), findsOneWidget);
    await tester.tap(find.byTooltip('移除账号 20230002'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '移除账号'));
    await tester.pumpAndSettle();
    expect(find.text('20230002'), findsNothing);
    expect(find.text('切换账号'), findsNothing);
    expect(find.text('添加账号'), findsOneWidget);
    expect(service.saved, ['20230001']);
    expect(service.switches, isEmpty);
  });

  testWidgets('横屏嵌套导航切换时防重复点击，切换后恢复学期并清空根栈', (tester) async {
    service.switching = Completer<bool>();
    await showAccounts(tester, nested: true, size: const Size(844, 390));
    final other = find.text('20230002');
    await tester.ensureVisible(other);
    await tester.tap(other);
    await tester.pump();
    await tester.tap(other);
    expect(service.switches, ['20230002']);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final remove = find.widgetWithIcon(
      IconButton,
      Icons.person_remove_outlined,
    );
    expect(tester.widget<IconButton>(remove).onPressed, isNull);
    service.switching!.complete(true);
    await tester.pumpAndSettle();
    expect(settings.selectedSemesterKey.value, '202602');
    expect(find.text('new home'), findsOneWidget);
    expect(root.currentState!.canPop(), isFalse);
    expect(
      find.byType(AccountManagementPage, skipOffstage: false),
      findsNothing,
    );
  });

  testWidgets('登录页改学号时清空预填密码，可直接选用其他已保存账号', (tester) async {
    await showAccounts(tester, login: true);
    final fields = find.byType(TextField);
    final password = tester.widget<TextField>(fields.at(1)).controller!;
    expect(password.text, 'test-password');
    await tester.enterText(fields.first, '20230003');
    expect(password.text, isEmpty);
    expect(find.text('已保存的账号'), findsOneWidget);
    expect(find.byIcon(Icons.person_remove_outlined), findsNothing);
    await tester.ensureVisible(find.text('20230002'));
    await tester.tap(find.text('20230002'));
    await tester.pumpAndSettle();
    expect(service.switches, ['20230002']);
    expect(find.text('new home'), findsOneWidget);
  });

  testWidgets('需要重新认证时只带入目标学号，取消后可继续使用旧账号', (tester) async {
    service.switching = Completer<bool>()..complete(false);
    await showAccounts(tester);
    await tester.tap(find.text('20230002'));
    await tester.pumpAndSettle();
    final fields = tester.widgetList<TextField>(find.byType(TextField));
    expect(fields.take(2).map((field) => field.controller!.text), [
      '20230002',
      '',
    ]);
    expect(fields.first.readOnly, isTrue);
    await tester.tap(find.byTooltip('显示密码'));
    await tester.pump();
    expect(find.byTooltip('隐藏密码'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).obscureText,
      isFalse,
    );
    expect(find.widgetWithText(AppBar, '重新登录教务账号'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '登录并切换账号'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('20230001'), findsOneWidget);
    expect(settings.selectedSemesterKey.value, isEmpty);
  });

  testWidgets('验证码重新加载成功后清除失败提示', (tester) async {
    await showAccounts(tester, login: true);
    final failure = find.textContaining('验证码加载失败');
    expect(failure, findsOneWidget);
    await tester.tap(find.text('获取验证码'));
    await tester.pumpAndSettle();
    final captcha = tester.widget<TextField>(find.byType(TextField).last);
    expect(captcha.controller!.text, '107');
    expect(failure, findsNothing);
  });

  testWidgets('横屏首屏展示手动表单，展开已保存账号后仍可切换', (tester) async {
    service.saved.add('20230003');
    await showAccounts(tester, login: true);
    final username = find.byType(TextField).first;
    await tester.enterText(username, '900000001');
    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(username).controller!.text, '900000001');
    expect(find.byType(TextField).hitTestable(), findsNWidgets(3));
    expect(find.text('20230003'), findsNothing);
    await tester.tap(find.text('已保存的账号'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('20230003'));
    await tester.pumpAndSettle();
    expect(service.switches, ['20230003']);
    expect(find.text('new home'), findsOneWidget);
  });

  testWidgets('大字号保留完整学号和各账号独立的移除操作', (tester) async {
    service.saved.add('900000003');
    await showAccounts(tester, size: const Size(320, 720), textScale: 2);
    expect(find.byTooltip('移除账号 20230002'), findsOneWidget);
    expect(find.byTooltip('移除账号 900000003'), findsOneWidget);
    final row = find.widgetWithText(ListTile, '900000003');
    await tester.ensureVisible(row);
    expect(tester.widget<ListTile>(row).leading, isNull);
    expect(find.text('900000003').hitTestable(), findsOneWidget);
  });

  for (final size in [const Size(400, 800), const Size(800, 300)]) {
    testWidgets(
      'SSO logout confirms and updates independently of academic credentials at $size',
      (tester) async {
        await showAccounts(tester, size: size);
        final row = find.widgetWithText(ListTile, '统一身份认证（SSO）');
        final logout = find.descendant(
          of: row,
          matching: find.byType(TextButton),
        );
        await tester.tap(logout);
        await tester.pumpAndSettle();
        expect(find.widgetWithText(AlertDialog, '退出统一认证'), findsOneWidget);
        expect(find.textContaining('教务账号仍保持登录'), findsOneWidget);
        await tester.tap(find.text('取消'));
        await tester.pumpAndSettle();
        expect(service.logoutCalls, 0);
        await tester.tap(logout);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, '退出登录'));
        await tester.pumpAndSettle();
        expect(service.logoutCalls, 1);
        expect(find.text('20230001'), findsOneWidget);
        expect(tester.widget<TextButton>(logout).onPressed, isNull);
        expect(find.text('未登录'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
