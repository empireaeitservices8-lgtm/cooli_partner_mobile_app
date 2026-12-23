import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cooli_partner/core/network/api_endpoints.dart';
import 'package:cooli_partner/core/network/dio_client.dart';
import 'package:cooli_partner/repositories/api/driver_api_repository.dart';

class _BankUpdateAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode({
        'bank_name': 'Example Bank',
        'bank_account_number': '12345678',
        'ifsc_code': 'EXAMPLE0001',
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DioClient client;
  late _BankUpdateAdapter adapter;
  late DriverApiRepositoryImpl repository;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    client = DioClient();
    adapter = _BankUpdateAdapter();
    client.dio.httpClientAdapter = adapter;
    repository = DriverApiRepositoryImpl(client: client);
  });

  test('bank account updates use PATCH on all supported account endpoints',
      () async {
    const bankName = 'Example Bank';
    const accountNumber = '12345678';
    const ifscCode = 'EXAMPLE0001';

    await repository.updateDriverBankAccount(
      driverId: 23,
      bankName: bankName,
      bankAccountNumber: accountNumber,
      ifscCode: ifscCode,
    );
    await repository.updateFleetBankAccount(
      bankName: bankName,
      bankAccountNumber: accountNumber,
      ifscCode: ifscCode,
    );
    await repository.updateBlackbuckBankAccount(
      blackbuckId: 23,
      bankName: bankName,
      bankAccountNumber: accountNumber,
      ifscCode: ifscCode,
    );
    await repository.updateRiderBankAccount(
      driverId: 23,
      bankName: bankName,
      bankAccountNumber: accountNumber,
      ifscCode: ifscCode,
    );

    expect(adapter.requests, hasLength(4));
    expect(adapter.requests.map((request) => request.method),
        everyElement('PATCH'));
    expect(
      adapter.requests.map((request) => request.path),
      containsAll([
        ApiEndpoints.driverBankAccount(),
        ApiEndpoints.fleetBankAccount,
        ApiEndpoints.blackbuckBankAccount(blackbuckId: 23),
        ApiEndpoints.updateRiderBankAccount,
      ]),
    );
  });
}
