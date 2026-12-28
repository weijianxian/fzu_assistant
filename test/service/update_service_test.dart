import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fzu_assistant/service/update_service.dart';

class _FailingAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException.connectionError(
      requestOptions: RequestOptions(path: '/'),
      reason: 'offline',
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(const {}));

  test('network failure is unknown, not up to date', () async {
    final dio = Dio()..httpClientAdapter = _FailingAdapter();
    final service = UpdateService(dio: dio);
    final result = await service.checkForUpdate();
    expect(result.status, VersionCompareResult.unknown);
  });
}
