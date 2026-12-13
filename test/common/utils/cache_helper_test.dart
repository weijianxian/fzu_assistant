import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/common/utils/cache_helper.dart';
import 'package:fzu_assistant/constants/sp_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('损坏的学期条目和截断的缓存不影响其他分片读取与重新写入', () async {
    SharedPreferences.setMockInitialValues({
      SpKeys.cacheExamRoomsMap: '{"202501":',
      SpKeys.cacheTermEventsMap: '{"A":false,"B":[1]}',
    });
    final maps = await CacheHelper.loadMaps([
      SpKeys.cacheExamRoomsMap,
      SpKeys.cacheTermEventsMap,
    ]);
    expect(maps[SpKeys.cacheExamRoomsMap], isEmpty);
    expect(maps[SpKeys.cacheTermEventsMap]!['B'], [1]);
    expect(
      await CacheHelper.loadForKey(
        SpKeys.cacheTermEventsMap,
        'A',
        (raw) => raw as List,
      ),
      isNull,
    );
    await CacheHelper.saveForKey(SpKeys.cacheExamRoomsMap, '202501', []);
    expect(await CacheHelper.loadMap(SpKeys.cacheExamRoomsMap), {'202501': []});
  });

  test('不同学期并发保存时合并缓存，过期写入不阻塞后续请求', () async {
    const key = SpKeys.cacheExamRoomsMap;
    await Future.wait([
      CacheHelper.saveForKey(key, '202501', ['A']),
      expectLater(
        CacheHelper.saveForKey(key, '202502', [
          'stale',
        ], guard: () => throw StateError('stale')),
        throwsStateError,
      ),
      CacheHelper.saveForKey(key, '202601', ['B']),
    ]);
    expect(await CacheHelper.loadMap(key), {
      '202501': ['A'],
      '202601': ['B'],
    });
    await Future.wait([
      CacheHelper.saveForKey(key, '202602', ['C']),
      CacheHelper.removeAll([key]),
    ]);
    expect(await CacheHelper.loadMap(key), isEmpty);
  });

  test('登出清理会删掉账号相关的课程与考场缓存', () async {
    await CacheHelper.saveForKey(SpKeys.cacheCoursesMap, '202501', {
      'courses': <dynamic>[],
    });
    await CacheHelper.saveForKey(
      SpKeys.cacheExamRoomsMap,
      '202501',
      <dynamic>[],
    );
    // 校历是全校通用的，不该跟着账号被清掉。
    await CacheHelper.saveMap(SpKeys.cacheSchoolCalendar, {
      'currentTerm': '202501',
      'terms': <dynamic>[],
    });

    await CacheHelper.removeAll(SpKeys.userScopedCacheKeys);

    final sp = await SharedPreferences.getInstance();
    expect(sp.getString(SpKeys.cacheCoursesMap), isNull);
    expect(sp.getString(SpKeys.cacheExamRoomsMap), isNull);
    expect(sp.getString(SpKeys.cacheSchoolCalendar), isNotNull);
  });
}
