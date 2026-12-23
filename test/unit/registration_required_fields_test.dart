import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cooli_partner/core/network/api_endpoints.dart';
import 'package:cooli_partner/core/network/dio_client.dart';
import 'package:cooli_partner/features/auth/screens/partner_registration_screen.dart';
import 'package:cooli_partner/providers/providers.dart';
import 'package:cooli_partner/repositories/api/driver_api_repository.dart';

class _FakeImagePickerPlatform extends ImagePickerPlatform {
  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    return XFile.fromData(
      Uint8List.fromList(List<int>.filled(32, 1)),
      name: 'test_doc.jpg',
      path: 'assets/images/heavy_truck.jpg',
    );
  }
}

class _StubRegistrationAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.path;
    if (path.contains(ApiEndpoints.rideVehicleTypes)) {
      return ResponseBody.fromString(
        jsonEncode([
          {
            'id': 1,
            'name': 'Bike',
            'description': 'Two wheeler',
            'service_name': 'ride',
            'is_active': true,
          },
          {
            'id': 2,
            'name': 'Auto',
            'description': 'Auto rickshaw',
            'service_name': 'ride',
            'is_active': true,
          },
          {
            'id': 3,
            'name': 'Car',
            'description': 'Standard car',
            'service_name': 'ride',
            'is_active': true,
          },
        ]),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (path.contains(ApiEndpoints.porterVehicleTypes)) {
      return ResponseBody.fromString(
        jsonEncode([
          {
            'id': 4,
            'name': 'Bike delivery',
            'description': 'Goods delivery bike',
            'service_name': 'goods',
            'is_active': true,
          },
          {
            'id': 5,
            'name': 'Mini truck',
            'description': 'Goods delivery truck',
            'service_name': 'goods',
            'is_active': true,
          },
        ]),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (path.contains(ApiEndpoints.transportVehicleTypes)) {
      return ResponseBody.fromString(
        jsonEncode([
          {
            'id': 6,
            'name': 'Small truck',
            'description': 'Commercial truck',
            'service_name': 'transport',
            'is_active': true,
          },
          {
            'id': 7,
            'name': 'Large truck',
            'description': 'Heavy commercial truck',
            'service_name': 'transport',
            'is_active': true,
          },
        ]),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }

    return ResponseBody.fromString(
      jsonEncode({'error': 'Not mocked: $path'}),
      404,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ImagePickerPlatform originalPlatform;
  late DioClient client;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    originalPlatform = ImagePickerPlatform.instance;
    ImagePickerPlatform.instance = _FakeImagePickerPlatform();

    client = DioClient();
    client.dio.httpClientAdapter = _StubRegistrationAdapter();
  });

  tearDown(() {
    ImagePickerPlatform.instance = originalPlatform;
  });

  Future<void> pumpRegistrationScreen(WidgetTester tester) async {
    final apiRepo = DriverApiRepositoryImpl(client: client);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioClientProvider.overrideWithValue(client),
          driverApiRepositoryProvider.overrideWithValue(apiRepo),
        ],
        child: const MaterialApp(home: PartnerRegistrationScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> clearSnackBars(WidgetTester tester) async {
    ScaffoldMessenger.of(
      tester.element(find.byType(PartnerRegistrationScreen)),
    ).clearSnackBars();
    await tester.pumpAndSettle();
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    await clearSnackBars(tester);
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  test('vehicle category APIs return categories for their partner services',
      () async {
    final repository = DriverApiRepositoryImpl(client: client);

    final rideTypes = await repository.getRideVehicleTypes();
    final porterTypes = await repository.getPorterVehicleTypes();
    final truckTypes = await repository.getTransportVehicleTypes();
    final fleetTypes = await repository.getTransportVehicleTypes();

    expect(rideTypes.map((type) => type.name), ['Bike', 'Auto', 'Car']);
    expect(
        porterTypes.map((type) => type.name), ['Bike delivery', 'Mini truck']);
    expect(truckTypes.map((type) => type.name), ['Small truck', 'Large truck']);
    expect(
      fleetTypes.map((type) => type.serviceName),
      everyElement('transport'),
    );
  });

  testWidgets(
    'Rider registration enforces required fields on every step (Steps 1 to 6)',
    (tester) async {
      await pumpRegistrationScreen(tester);

      // Step 1: Mandatory Full Legal Name shows * and inline errors appear immediately on step
      expect(find.textContaining('Step 1 of 6'), findsOneWidget);
      expect(find.text('*'), findsOneWidget);
      await tapButton(tester, 'NEXT STEP');
      expect(
        find.text('Please take or upload your profile selfie to continue.'),
        findsOneWidget,
      );
      expect(
        find.text('Please enter your full legal name to continue.'),
        findsOneWidget,
      );
      expect(find.textContaining('Step 1 of 6'), findsOneWidget);

      // Pick selfie via camera button, inline name error remains until resolved
      await clearSnackBars(tester);
      await tester.ensureVisible(find.textContaining('REAL CAMERA SELFIE'));
      await tester.tap(find.textContaining('REAL CAMERA SELFIE'));
      await tester.pumpAndSettle();
      expect(find.text('✓ SELFIE VERIFIED'), findsOneWidget);
      expect(
        find.text('Please take or upload your profile selfie to continue.'),
        findsNothing,
      );

      await tapButton(tester, 'NEXT STEP');
      expect(
        find.text('Please enter your full legal name to continue.'),
        findsOneWidget,
      );
      expect(find.textContaining('Step 1 of 6'), findsOneWidget);

      // Fill Full Legal Name -> advances to Step 2
      await tester.ensureVisible(
        find.widgetWithText(TextFormField, 'e.g. Rahul Kumar'),
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. Rahul Kumar'),
        'Maya Nair',
      );
      await tapButton(tester, 'NEXT STEP');
      expect(find.textContaining('Step 2 of 6'), findsOneWidget);

      // Step 2: Empty email blocks progress
      await tapButton(tester, 'NEXT STEP');
      expect(find.text('Please enter your email address.'), findsOneWidget);
      expect(find.textContaining('Step 2 of 6'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. rahul@gmail.com'),
        'maya@gmail.com',
      );
      await tapButton(tester, 'NEXT STEP');
      expect(find.textContaining('Step 3 of 6'), findsOneWidget);

      // Step 3: Empty city blocks progress
      await tapButton(tester, 'NEXT STEP');
      expect(
        find.text('Please enter your primary operating city.'),
        findsOneWidget,
      );
      expect(find.textContaining('Step 3 of 6'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. Kochi, Thrissur, Kozhikode'),
        'Kochi',
      );
      await tapButton(tester, 'NEXT STEP');
      expect(find.text('Step 4 of 6: Vehicle Details'), findsOneWidget);
      expect(find.text('Vehicle Details'), findsOneWidget);
      expect(find.text('Add your vehicle details'), findsOneWidget);
      expect(
        find.text(
          'Add your initial vehicle for rides, goods delivery, or freight.',
        ),
        findsNothing,
      );
      expect(find.text('Vehicle Category'), findsOneWidget);
      expect(find.text('Make & Model'), findsOneWidget);
      expect(find.text('Vehicle Registration Number'), findsOneWidget);
      expect(find.text('Upload RC Book'), findsOneWidget);
      expect(
        find.text('Upload RC Book for fast RTO verification.'),
        findsNothing,
      );
      expect(find.text('RC Upload'), findsOneWidget);
      expect(
        find.text('Vehicle Registration Certificate Copy (Front & Back)'),
        findsNothing,
      );
      expect(find.text('Vehicle Supporting Documents'), findsNothing);
      expect(find.text('Vehicle Registration'), findsNothing);

      // Step 4: Missing Make & Model, Reg Number, and RC Upload all show inline errors immediately
      expect(find.text('*'), findsNWidgets(3));
      await tapButton(tester, 'NEXT STEP');
      expect(
        find.text('Please enter vehicle make & model name.'),
        findsOneWidget,
      );
      expect(
        find.text('Please enter vehicle registration number.'),
        findsOneWidget,
      );
      expect(
        find.text('Please upload your RC Book document to continue.'),
        findsOneWidget,
      );
      expect(find.textContaining('Step 4 of 6'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. Maruti Dzire Tour'),
        'Honda Activa',
      );
      await tapButton(tester, 'NEXT STEP');
      expect(
        find.text('Please enter vehicle registration number.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. KL 07 AB 1234'),
        'KL 07 BK 1234',
      );
      await tapButton(tester, 'NEXT STEP');
      expect(
        find.text('Please upload your RC Book document to continue.'),
        findsOneWidget,
      );
      expect(find.textContaining('Step 4 of 6'), findsOneWidget);

      // Upload RC -> advances to Step 5
      await clearSnackBars(tester);
      await tester.ensureVisible(find.text('Upload or Scan RC Upload'));
      await tester.tap(find.text('Upload or Scan RC Upload'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take Photo with Camera'));
      await tester.pumpAndSettle();

      await tapButton(tester, 'NEXT STEP');
      expect(
        find.text('Step 5 of 6: Driving License Details'),
        findsOneWidget,
      );
      expect(find.text('Driving License Details'), findsOneWidget);
      expect(find.text('Driving License (DL) Number'), findsOneWidget);
      expect(find.text('Driving License'), findsOneWidget);
      expect(find.text('Official Documents'), findsNothing);
      expect(find.text('RC Book Registration Number'), findsNothing);
      expect(find.text('Auto-verification Enabled'), findsNothing);

      // Step 5: Missing DL Number and Driving License upload show inline errors immediately
      expect(find.text('*'), findsNWidgets(2));
      await tapButton(tester, 'NEXT STEP');
      expect(
        find.text('Please enter your Driving License (DL) number.'),
        findsOneWidget,
      );
      expect(
        find.text('Please upload your Driving License to continue.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. KL-07-2015-0049210'),
        'KL07DL123456',
      );
      await tapButton(tester, 'NEXT STEP');
      expect(
        find.text('Please upload your Driving License to continue.'),
        findsOneWidget,
      );

      await clearSnackBars(tester);
      await tester.ensureVisible(
        find.text('Upload or Scan Driving License'),
      );
      await tester.tap(find.text('Upload or Scan Driving License'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take Photo with Camera'));
      await tester.pumpAndSettle();

      await tapButton(tester, 'NEXT STEP');
      expect(find.textContaining('Step 6 of 6'), findsOneWidget);

      // Step 6: Bank fields are all marked mandatory and show inline errors immediately
      expect(find.text('*'), findsNWidgets(3));
      await tapButton(tester, 'SUBMIT REGISTRATION');
      expect(find.text('Please enter your bank name.'), findsOneWidget);
      expect(
        find.text('Please enter your bank account number.'),
        findsOneWidget,
      );
      expect(find.text('Please enter your bank IFSC code.'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. HDFC Bank Ltd.'),
        'HDFC Bank',
      );
      await tapButton(tester, 'SUBMIT REGISTRATION');
      expect(
        find.text('Please enter your bank account number.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. 50100452189245'),
        '13358898889',
      );
      await tapButton(tester, 'SUBMIT REGISTRATION');
      expect(find.text('Please enter your bank IFSC code.'), findsOneWidget);
    },
  );

  testWidgets(
    'Fleet Owner registration enforces required fields including Bank Details on Step 4',
    (tester) async {
      await pumpRegistrationScreen(tester);

      await tester.tap(find.text('Fleet Owner'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Step 1 of 5'), findsOneWidget);

      await clearSnackBars(tester);
      await tester.ensureVisible(find.textContaining('REAL CAMERA SELFIE'));
      await tester.tap(find.textContaining('REAL CAMERA SELFIE'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.widgetWithText(TextFormField, 'e.g. Rahul Kumar'),
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. Rahul Kumar'),
        'Ajith Fleet',
      );
      await tapButton(tester, 'NEXT STEP');

      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. rahul@gmail.com'),
        'ajith@fleet.com',
      );
      await tapButton(tester, 'NEXT STEP');

      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. Kochi, Thrissur, Kozhikode'),
        'Kochi',
      );
      await tapButton(tester, 'NEXT STEP');

      expect(find.textContaining('Step 4 of 5: Bank Details'), findsOneWidget);
      await tapButton(tester, 'NEXT STEP');
      expect(find.text('Please enter your bank name.'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. HDFC Bank Ltd.'),
        'HDFC Bank',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. 50100452189245'),
        '13358898889',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. HDFC0001248'),
        'HDFC0001248',
      );
      await tapButton(tester, 'NEXT STEP');

      expect(
        find.textContaining('Step 5 of 5: Document Submission'),
        findsOneWidget,
      );
      expect(find.text('PAN Card'), findsOneWidget);
      expect(find.text('Aadhaar Card'), findsOneWidget);
      expect(find.text('Verification Pending'), findsNothing);
      await tapButton(tester, 'SUBMIT REGISTRATION');
      expect(find.text('Please enter your PAN number.'), findsOneWidget);
      expect(
        find.text('Please upload your PAN Card document to continue.'),
        findsOneWidget,
      );
      expect(
        find.text('Please upload your Aadhaar Card document to continue.'),
        findsOneWidget,
      );
    },
  );
}
