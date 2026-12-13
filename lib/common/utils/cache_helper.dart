import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:fzu_assistant/common/utils/widget_preference_bridge.dart';
import 'package:fzu_assistant/constants/sp_keys.dart';

/// SharedPreferences 按 key 存取 JSON Map 的泛型工具。
abstract final class CacheHelper {
  static final changes = ValueNotifier<int>(0);
  static final _writes = <String, Future<void>>{};

  // SharedPreferences 没有按学期更新 JSON 的原子操作，读取也要放在队列内。
  static Future<void> _serializeWrite(
    String key,
    Future<void> Function() write,
  ) async {
    final previous = _writes[key];
    final done = Completer<void>();
    _writes[key] = done.future;
    try {
      if (previous != null) await previous;
      await write();
    } finally {
      if (_writes[key] == done.future) _writes.remove(key);
      done.complete();
    }
  }

  /// 一次刷新后同步取出所有输入，避免同一份快照混用后台更新前后的数据。
  static Future<Map<String, Map<String, dynamic>>> loadMaps(
    Iterable<String> keys,
  ) async {
    final sp = await SharedPreferences.getInstance();
    if (WidgetPreferenceBridge.nativeSupported) await sp.reload();
    return {for (final key in keys) key: _decode(sp.get(key), key)};
  }

  static Map<String, dynamic> _decode(Object? raw, String key) {
    if (raw is String) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) return decoded;
      } on FormatException {
        // 其他分片可在下次成功请求后重新填充。
      }
    }
    // 校历损坏时必须让发布端撤销旧快照，不能发布缺少学期的日历。
    if (raw != null && key == SpKeys.cacheSchoolCalendar) {
      throw const FormatException('校历缓存格式无效');
    }
    return {};
  }

  static Future<Map<String, dynamic>> loadMap(String spKey) async =>
      (await loadMaps([spKey]))[spKey]!;

  /// 将整个 [map] 写入 [spKey]。
  static Future<void> saveMap(
    String spKey,
    Map<String, dynamic> map, {
    void Function()? guard,
  }) => _serializeWrite(spKey, () => _writeMap(spKey, map, guard));

  static Future<void> _writeMap(
    String spKey,
    Map<String, dynamic> map,
    void Function()? guard,
  ) async {
    final sp = await SharedPreferences.getInstance();
    final saved = await WidgetPreferenceBridge.write(
      sp,
      spKey,
      jsonEncode(map),
      guard: guard,
    );
    if (!saved) throw StateError('缓存写入失败');
    changes.value++;
  }

  /// 从 [spKey] 的 Map 中读取 [termKey] 对应的条目，用 [fromJson] 反序列化。
  static Future<T?> loadForKey<T>(
    String spKey,
    String termKey,
    T Function(dynamic json) fromJson,
  ) async {
    final map = await loadMap(spKey);
    final entry = map[termKey];
    if (entry == null) return null;
    try {
      return fromJson(entry);
    } on TypeError {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// 将 [value] 序列化后存入 [spKey] Map 的 [termKey] 条目。
  static Future<void> saveForKey(
    String spKey,
    String termKey,
    dynamic value, {
    void Function()? guard,
  }) async {
    if (WidgetPreferenceBridge.nativeSupported &&
        (WidgetPreferenceBridge.isCourseCache(spKey) ||
            spKey == SpKeys.cacheHolidayAdjustmentsMap)) {
      await WidgetPreferenceBridge.writeCacheTerm(
        await SharedPreferences.getInstance(),
        spKey,
        termKey,
        jsonEncode(value),
        guard: guard,
      );
      changes.value++;
      return;
    }
    await _serializeWrite(spKey, () async {
      guard?.call();
      final map = await loadMap(spKey);
      map[termKey] = value;
      await _writeMap(spKey, map, guard);
    });
  }

  /// 整份删除 [spKeys] 指定的缓存（含其中所有学期分片）。
  static Future<void> removeAll(Iterable<String> spKeys) async {
    for (final key in spKeys) {
      await _serializeWrite(key, () async {
        final sp = await SharedPreferences.getInstance();
        if (!await WidgetPreferenceBridge.write(sp, key, null)) {
          throw StateError('缓存删除失败');
        }
      });
    }
    changes.value++;
  }
}
