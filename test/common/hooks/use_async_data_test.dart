import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/common/hooks/use_async_data.dart';
import 'package:fzu_assistant/common/utils/error_message.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/service/api/session_expired_exception.dart';

void main() {
  test('网络错误只显示本地化提示，教务错误保留具体原因', () {
    final options = RequestOptions(path: '/example?private=hidden');
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      for (final (type, message) in [
        (DioExceptionType.connectionTimeout, l10n.requestTimedOut),
        (DioExceptionType.connectionError, l10n.connectionFailed),
        (DioExceptionType.badCertificate, l10n.sslWarning),
        (DioExceptionType.badResponse, l10n.requestFailed),
      ]) {
        final error = DioException(
          requestOptions: options,
          type: type,
          message: 'private server response',
        );
        expect(userErrorMessage(error, l10n), message);
      }
      final expired = DioException(
        requestOptions: options,
        error: const SessionExpiredException(),
      );
      expect(userErrorMessage(expired, l10n), l10n.ssoSessionExpired);
      const reason = '教务处成绩缺少学期或课程名称，请稍后重试';
      expect(userErrorMessage(StateError(reason), l10n), reason);
      expect(userErrorMessage(Exception(reason), l10n), reason);
      expect(
        userErrorMessage(const FormatException(reason, 'private'), l10n),
        reason,
      );
    }
  });

  testWidgets('初次加载、刷新失败和恢复保留正确的数据及更新时间', (tester) async {
    final requests = List.generate(3, (_) => Completer<String>());
    var calls = 0;
    late AsyncData<String> result;
    await tester.pumpWidget(
      HookBuilder(
        builder: (_) {
          result = useAsyncData(() => requests[calls++].future);
          return const SizedBox.shrink();
        },
      ),
    );
    expect(calls, 1);
    expect(result.loading, isTrue);
    expect(result.data, isNull);
    requests[0].complete('first');
    await tester.pumpAndSettle();
    final updatedAt = result.updatedAt;
    expect(result.data, 'first');
    expect(result.loading, isFalse);
    expect(updatedAt, isNotNull);

    final failed = result.refresh();
    await tester.pump();
    expect(result.data, 'first');
    expect(result.loading, isFalse);
    requests[1].completeError(StateError('offline'));
    await failed;
    await tester.pump();
    expect(result.data, 'first');
    expect(result.updatedAt, updatedAt);
    expect(result.error, 'offline');

    final recovered = result.refresh();
    requests[2].complete('recovered');
    await recovered;
    await tester.pump();
    expect(result.data, 'recovered');
    expect(result.error, isNull);
    expect(calls, 3); // 重建不会再次自动请求。
  });

  testWidgets('旧请求失败不覆盖最新结果或触发成功回调', (tester) async {
    final first = Completer<String>();
    final second = Completer<String>();
    var calls = 0;
    final loaded = <String>[];
    late AsyncData<String> result;
    await tester.pumpWidget(
      HookBuilder(
        builder: (_) {
          result = useAsyncData(
            () => calls++ == 0 ? first.future : second.future,
            onLoaded: loaded.add,
          );
          return const SizedBox.shrink();
        },
      ),
    );
    final latest = result.refresh();
    second.complete('latest');
    await latest;
    await tester.pump();
    first.completeError(StateError('stale'));
    await tester.pump();
    expect(result.data, 'latest');
    expect(result.error, isNull);
    expect(result.loading, isFalse);
    expect(loaded, ['latest']);
  });

  testWidgets('初次查询失败后点重试收起错误，即使有空的初始数据也显示加载状态', (tester) async {
    final retry = Completer<List<int>>();
    var calls = 0;
    late AsyncData<List<int>> result;
    await tester.pumpWidget(
      HookBuilder(
        builder: (_) {
          result = useAsyncData(
            () => calls++ == 0
                ? Future.error(StateError('offline'))
                : retry.future,
            initialData: const <int>[],
          );
          return const SizedBox.shrink();
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(result.error, 'offline');
    final pending = result.refresh();
    await tester.pump();
    expect(result.loading, isTrue);
    expect(result.error, isNull);
    retry.complete([1]);
    await pending;
    await tester.pump();
    expect(result.loading, isFalse);
    expect(result.data, [1]);
  });

  for (final fails in [false, true]) {
    testWidgets('页面卸载后查询结束不更新状态（失败=$fails）', (tester) async {
      final request = Completer<String>();
      var loaded = false;
      await tester.pumpWidget(
        HookBuilder(
          builder: (_) {
            useAsyncData(() => request.future, onLoaded: (_) => loaded = true);
            return const SizedBox.shrink();
          },
        ),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      if (fails) {
        request.completeError(StateError('offline'));
      } else {
        request.complete('late');
      }
      await tester.pump();
      expect(loaded, isFalse);
      expect(tester.takeException(), isNull);
    });
  }
}
