import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:fzu_assistant/common/utils/cache_helper.dart';
import 'package:fzu_assistant/common/utils/widget_preference_bridge.dart';
import 'package:fzu_assistant/constants/sp_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 在请求发起时绑定学号。异步回调不能通过读取当前账号改写其他人的缓存。
class AccountCache {
  AccountCache(String? account)
    : _suffix = sha256.convert(utf8.encode(account ?? '')).toString();

  final String _suffix;
  String _key(String name) => '$name.$_suffix';
  String get courses => _key(SpKeys.cacheCoursesMap);
  String get exams => _key(SpKeys.cacheExamRoomsMap);
  String get changes => _key(SpKeys.academicChanges);
  String get terms => _key(SpKeys.termsList);
  String get semester => _key(SpKeys.selectedSemester);

  Future<void> clear() => CacheHelper.removeAll([
    ...SpKeys.userScopedCacheKeys.map(_key),
    semester,
  ]);

  /// 只接受升级前安全存储中的账号。部分迁移后重试时，以已落盘的新分片为准。
  static Future<void> migrateLegacy(String? previousAccount) async {
    final sp = await SharedPreferences.getInstance();
    if (WidgetPreferenceBridge.nativeSupported) await sp.reload();
    final owner = previousAccount == null || previousAccount.isEmpty
        ? null
        : AccountCache(previousAccount);
    for (final key in SpKeys.userScopedCacheKeys) {
      if (!sp.containsKey(key)) continue;
      final value = sp.get(key);
      if (owner != null &&
          value is String &&
          !sp.containsKey(owner._key(key))) {
        if (!await WidgetPreferenceBridge.write(sp, owner._key(key), value)) {
          throw StateError('账号缓存迁移失败');
        }
      }
      if (!await WidgetPreferenceBridge.write(sp, key, null)) {
        throw StateError('旧版缓存清理失败');
      }
    }
    final selected = sp.get(SpKeys.selectedSemester);
    if (owner != null &&
        selected is String &&
        !sp.containsKey(owner.semester)) {
      if (!await sp.setString(owner.semester, selected)) {
        throw StateError('学期设置迁移失败');
      }
    }
  }
}
