import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/common/utils/cache_helper.dart';
import 'package:fzu_assistant/constants/sp_keys.dart';
import 'package:fzu_assistant/service/account_cache.dart';
import 'package:fzu_assistant/service/auth_storage.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final auth = AuthStorage();
  final a = AccountCache('student-a');
  final b = AccountCache('student-b');
  Map<String, dynamic> session(String account) => {
    'studentId': account,
    'userId': 'id-$account',
    'cookies': ['session=$account'],
  };

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      'fzu_username': 'student-a',
      'fzu_password': 'a-password',
      'fzu_academic_session': jsonEncode(session('student-a')),
    });
    SharedPreferences.setMockInitialValues({
      SpKeys.cacheCoursesMap: '{"202601":{"courses":[]}}',
      SpKeys.cacheExamRoomsMap: '{"202601":[]}',
      SpKeys.academicChanges: '{"account":"student-a","history":[]}',
      SpKeys.termsList: '["202601"]',
      SpKeys.selectedSemester: '202601',
      SpKeys.cacheSchoolCalendar: '{"currentTerm":"202601"}',
    });
  });

  test('旧安装迁移保留登录、离线课表和学业动态，重复启动不会覆盖新数据', () async {
    await auth.initialize();
    expect(await auth.savedAccounts(), ['student-a']);
    expect(await auth.loadAcademicSession(), session('student-a'));
    expect((await auth.loadCredentials())?.password, 'a-password');
    final sp = await SharedPreferences.getInstance();
    expect(
      sp.getKeys().intersection(SpKeys.userScopedCacheKeys.toSet()),
      isEmpty,
    );
    expect(await CacheHelper.loadMap(a.courses), contains('202601'));
    expect(await CacheHelper.loadMap(a.exams), contains('202601'));
    expect((await CacheHelper.loadMap(a.changes))['account'], 'student-a');
    expect(await CacheHelper.loadMap(b.courses), isEmpty);
    expect(sp.getKeys().any((key) => key.contains('student-a')), isFalse);
    expect(sp.getString(a.terms), '["202601"]');
    expect(sp.getString(a.semester), '202601');
    await CacheHelper.saveMap(a.exams, {'202602': []});
    await auth.initialize();
    expect(await CacheHelper.loadMap(a.exams), {'202602': []});
    final secure = await const FlutterSecureStorage().readAll();
    expect(secure, isNot(contains('fzu_password')));
    expect(secure, isNot(contains('fzu_academic_session')));
  });

  test('无旧凭据时首个新账号不继承遗留数据，跨账号会话拒绝写入', () async {
    FlutterSecureStorage.setMockInitialValues({});
    await auth.initialize();
    await auth.saveCredentials('student-b', 'b-password');
    await expectLater(
      auth.saveCredentials('student-b', 'other', session: session('student-a')),
      throwsStateError,
    );
    expect((await auth.loadCredentials())?.password, 'b-password');
    expect(await auth.loadAcademicSession(), isNull);
    expect(await CacheHelper.loadMap(b.exams), isEmpty);
    expect(await CacheHelper.loadMap(b.courses), isEmpty);
  });

  test('并发续期和激活按账号保存，退出只清理指定账号', () async {
    await auth.initialize();
    await Future.wait([
      auth.saveCredentials(
        'student-b',
        'b-password',
        session: session('student-b'),
      ),
      auth.saveAcademicSession({...session('student-a'), 'userId': 'renewed'}),
    ]);
    expect(await auth.savedAccounts(), ['student-a', 'student-b']);
    expect((await auth.loadCredentials())?.username, 'student-b');
    expect(await auth.loadAcademicSession(), session('student-b'));
    expect(
      (await auth.loadAcademicSession(username: 'student-a'))?['userId'],
      'renewed',
    );
    await CacheHelper.saveMap(b.courses, {
      '202601': {
        'courses': ['B'],
      },
    });
    await a.clear();
    await auth.clearCredentials(username: 'student-a');
    expect(await auth.savedAccounts(), ['student-b']);
    expect((await auth.loadCredentials())?.username, 'student-b');
    expect(await CacheHelper.loadMap(a.courses), isEmpty);
    expect((await CacheHelper.loadMap(b.courses))['202601']['courses'], ['B']);
    expect(await CacheHelper.loadMap(SpKeys.cacheSchoolCalendar), isNotEmpty);
  });

  test('手动选择和可用学期列表随账号切换', () async {
    await auth.initialize();
    final settings = AppSettings();
    addTearDown(settings.dispose);
    await settings.load();
    await settings.bindAcademicAccount('student-a');
    expect(settings.selectedSemesterKey.value, '202601');
    await settings.bindAcademicAccount('student-b');
    expect(settings.selectedSemesterKey.value, isEmpty);
    expect(settings.termsKey.value, isEmpty);
    settings.termsKey.value = ['202602'];
    settings.selectedSemesterKey.value = '202602';
    await settings.bindAcademicAccount('student-a');
    expect(settings.termsKey.value, ['202601']);
    expect(settings.selectedSemesterKey.value, '202601');
    await settings.bindAcademicAccount('student-b');
    expect(settings.termsKey.value, ['202602']);
    expect(settings.selectedSemesterKey.value, '202602');
  });
}
