import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cooli_partner/core/network/api_endpoints.dart';
import 'package:cooli_partner/core/network/dio_client.dart';
import 'package:cooli_partner/repositories/api/driver_api_repository.dart';

class _DeleteAccountAdapter implements HttpClientAdapter {
  RequestOptions? request;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    return ResponseBody.fromString('', 204);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('account deletion calls DELETE on the current driver resource',
      () async {
    SharedPreferences.setMockInitialValues({});
    final client = DioClient();
    final adapter = _DeleteAccountAdapter();
    client.dio.httpClientAdapter = adapter;
    final repository = DriverApiRepositoryImpl(client: client);

    await repository.deleteAccount(driverId: '42');

    expect(adapter.request?.method, 'DELETE');
    expect(adapter.request?.path, ApiEndpoints.driverById('42'));
  });
}
