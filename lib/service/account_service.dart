import 'package:fzu_assistant/service/account_cache.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/api/sso_service.dart';
import 'package:fzu_assistant/service/auth_storage.dart';

typedef AccountStatus = ({String? academicAccount, bool ssoSignedIn});

class AccountService {
  AccountService({
    AuthStorage? auth,
    SsoService? sso,
    this.createLoginClient = ApiClient.forLogin,
    Future<void> Function()? clearAcademicSession,
  }) : auth = auth ?? AuthStorage(),
       sso = sso ?? SsoService.instance,
       _clearAcademicSession =
           clearAcademicSession ?? ApiClient.instance.clearSession;
  static final instance = AccountService();
  final AuthStorage auth;
  final SsoService sso;
  final ApiClient Function() createLoginClient;
  final Future<void> Function() _clearAcademicSession;
  bool _changing = false;

  Future<T> _change<T>(Future<T> Function() operation) async {
    if (_changing) throw StateError('正在处理账号，请稍后重试');
    _changing = true;
    try {
      return await operation();
    } finally {
      _changing = false;
    }
  }

  Future<AccountStatus> loadStatus() async {
    final account = (await auth.loadCredentials())?.username;
    return (
      academicAccount: account,
      ssoSignedIn: account != null && await sso.hasSession(),
    );
  }

  Future<List<String>> savedAccounts() => auth.savedAccounts();

  Future<void> login(
    ApiClient candidate, {
    required String username,
    required String password,
    required String captcha,
    required bool adding,
  }) => _change(() async {
    await auth.initialize();
    final previous = await auth.loadCredentials();
    var credentials = (username: username, password: password);
    try {
      await candidate.login(username, password, captcha);
    } catch (_) {
      if (adding ||
          previous?.username != username ||
          !await candidate.restoreCachedSession(username: username)) {
        rethrow;
      }
      credentials = previous!;
    }
    await _activate(candidate, credentials, previous?.username);
  });

  Future<void> _activate(
    ApiClient candidate,
    AcademicCredentials credentials,
    String? previous,
  ) async {
    final api = ApiClient.instance;
    final current = api.studentId ?? previous;
    Future<void> commit() =>
        api.activateLogin(candidate, credentials, auth, previous: current);
    if (current == null) {
      await commit();
    } else {
      await sso.changeAccount(commit);
    }
  }

  /// 返回 false 时需要用户重新输入密码，当前登录和缓存仍可用。
  Future<bool> switchTo(String username) => _change(() async {
    final previous = (await auth.loadCredentials())?.username;
    if (previous == username && username == ApiClient.instance.studentId) {
      return true;
    }
    final credentials = await auth.loadCredentials(username: username);
    if (credentials == null) return false;
    final candidate = createLoginClient();
    try {
      if (!await candidate.trySavedAccount(credentials)) return false;
      await _activate(candidate, credentials, previous);
      return true;
    } finally {
      candidate.dio.close(force: true);
    }
  });

  Future<void> removeAccount(String username) => _change(() async {
    if ((await auth.loadCredentials())?.username == username ||
        ApiClient.instance.studentId == username) {
      throw StateError('当前账号请使用退出登录');
    }
    if (!(await savedAccounts()).contains(username)) return;
    await sso.removeSavedAccount(username);
    await AccountCache(username).clear();
    await auth.clearCredentials(username: username);
  });

  Future<void> logoutSso() => _change(sso.logout);

  Future<void> logoutAcademic() => _change(
    () => sso.logout(
      clearAcademic: () async {
        await _clearAcademicSession();
        await auth.clearCredentials();
      },
    ),
  );
}
