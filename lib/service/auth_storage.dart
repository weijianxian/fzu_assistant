import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:fzu_assistant/common/utils/serial_queue.dart';
import 'package:fzu_assistant/service/account_cache.dart';

typedef AcademicCredentials = ({String username, String password});

/// 当前账号、凭据与对应的历史会话在一次安全存储写入中切换。
/// 后台 isolate 仅读取，所有前台实例共用同一条写入队列。
class AuthStorage {
  static const _storage = FlutterSecureStorage(
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );
  static const _key = 'fzu_academic_accounts_v2';
  static const _legacyUser = 'fzu_username';
  static const _legacyPass = 'fzu_password';
  static const _legacySession = 'fzu_academic_session';
  static final _writes = SerialQueue();

  Future<_Accounts> _read() async {
    final raw = await _storage.read(key: _key);
    if (raw != null) return _Accounts.decode(raw);
    final account = await _storage.read(key: _legacyUser);
    final password = await _storage.read(key: _legacyPass);
    final result = _Accounts();
    if (account == null || account.isEmpty || password == null) return result;
    result.active = account;
    final record = result.entries[account] = <String, dynamic>{
      'password': password,
    };
    final oldSession = await _storage.read(key: _legacySession);
    if (oldSession != null) {
      try {
        final session = jsonDecode(oldSession);
        if (session is Map && session['studentId'] == account) {
          record['session'] = session;
        }
      } on FormatException {
        // 损坏的旧 Cookie 不妨碍用凭据重新登录。
      }
    }
    return result;
  }

  Future<void> _write(_Accounts accounts) => _storage.write(
    key: _key,
    value: jsonEncode({
      'active': accounts.active,
      'accounts': accounts.entries,
    }),
  );

  /// 仅在前台启动或首次登录前迁移。先复制账号分片，再提交新的凭据记录。
  Future<void> initialize() => _writes.run(() async {
    if (await _storage.read(key: _key) == null) {
      final accounts = await _read();
      await AccountCache.migrateLegacy(accounts.active);
      await _write(accounts);
    }
    for (final key in [_legacyUser, _legacyPass, _legacySession]) {
      if (await _storage.containsKey(key: key)) await _storage.delete(key: key);
    }
  });

  Future<List<String>> savedAccounts() async {
    final accounts = await _read();
    return [
      for (final entry in accounts.entries.entries)
        if (entry.value['password'] is String) entry.key,
    ];
  }

  Future<AcademicCredentials?> loadCredentials({String? username}) async {
    final accounts = await _read();
    final name = username ?? accounts.active;
    final password = accounts.entries[name]?['password'];
    if (name == null || password is! String) return null;
    return (username: name, password: password);
  }

  Future<void> saveCredentials(
    String username,
    String password, {
    Map<String, dynamic>? session,
  }) => _writes.run(() async {
    if (username.isEmpty ||
        (session != null && session['studentId'] != username)) {
      throw StateError('登录会话与账号不一致');
    }
    final accounts = await _read();
    final record = accounts.entries[username] ??= {};
    record['password'] = password;
    if (session != null) record['session'] = session;
    accounts.active = username;
    await _write(accounts);
  });

  Future<void> saveAcademicSession(
    Map<String, dynamic> session, {
    void Function()? guard,
  }) => _writes.run(() async {
    final account = session['studentId'] as String;
    final accounts = await _read();
    guard?.call();
    (accounts.entries[account] ??= {})['session'] = session;
    await _write(accounts);
  });

  Future<Map<String, dynamic>?> loadAcademicSession({String? username}) async {
    final accounts = await _read();
    final name = username ?? accounts.active;
    final session = accounts.entries[name]?['session'];
    if (session is! Map<String, dynamic> || session['studentId'] != name) {
      return null;
    }
    return session;
  }

  Future<void> clearAcademicSession({String? username}) =>
      _writes.run(() async {
        final accounts = await _read();
        final name = username ?? accounts.active;
        final record = accounts.entries[name];
        if (record == null) return;
        record.remove('session');
        if (record.isEmpty) accounts.entries.remove(name);
        await _write(accounts);
      });

  Future<void> clearCredentials({String? username}) => _writes.run(() async {
    final accounts = await _read();
    final name = username ?? accounts.active;
    accounts.entries.remove(name);
    if (name == accounts.active) accounts.active = null;
    await _write(accounts);
  });
}

class _Accounts {
  String? active;
  final entries = <String, Map<String, dynamic>>{};

  static _Accounts decode(String raw) {
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final result = _Accounts()..active = data['active'] as String?;
      result.entries.addAll(
        Map<String, Map<String, dynamic>>.from(data['accounts'] as Map),
      );
      return result;
    } on FormatException {
      throw StateError('本机账号记录损坏');
    } on TypeError {
      throw StateError('无法识别本机账号记录');
    }
  }
}
