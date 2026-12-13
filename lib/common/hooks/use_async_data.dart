import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/utils/error_message.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';

/// 查询结果与刷新入口；刷新期间保留旧数据，失败时保留上次更新时间。
class AsyncData<T> {
  final T? data;
  final bool loading;
  final String? error;
  final DateTime? updatedAt;
  final Future<void> Function({Future<T> Function()? load}) refresh;

  const AsyncData({
    required this.data,
    required this.loading,
    required this.error,
    required this.updatedAt,
    required this.refresh,
  });
}

/// 自动执行一次查询，统一处理错误、卸载和并发刷新，只有最新请求能更新页面。
AsyncData<T> useAsyncData<T>(
  Future<T> Function() fetch, {
  T? initialData,
  void Function(T data)? onLoaded,
}) {
  final context = useContext();
  final l10n = AppLocalizations.of(context);
  final data = useState<T?>(initialData);
  final loading = useState(true);
  final error = useState<String?>(null);
  final updatedAt = useState<DateTime?>(null);
  final fetchRef = useRef(fetch)..value = fetch;
  final onLoadedRef = useRef(onLoaded)..value = onLoaded;
  final serial = useRef(0);

  Future<void> refresh({Future<T> Function()? load}) async {
    if (!context.mounted) return;
    final request = ++serial.value;
    bool isLatest() => context.mounted && request == serial.value;
    // initialData 可能只是空列表，首次成功前重试仍需显示加载状态。
    loading.value = updatedAt.value == null;
    error.value = null;
    try {
      final result = await (load ?? fetchRef.value)();
      if (!isLatest()) return;
      data.value = result;
      updatedAt.value = DateTime.now();
      onLoadedRef.value?.call(result);
    } catch (e) {
      if (isLatest()) error.value = userErrorMessage(e, l10n);
    } finally {
      if (isLatest()) loading.value = false;
    }
  }

  useEffect(() {
    refresh();
    return null;
  }, const []);

  return AsyncData(
    data: data.value,
    loading: loading.value,
    error: error.value,
    updatedAt: updatedAt.value,
    refresh: refresh,
  );
}
