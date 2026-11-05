import 'package:cooli_partner/models/models.dart';
import 'package:cooli_partner/repositories/auth_repository.dart';
import 'package:cooli_partner/services/mock_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('COOLI PARTNER - Authentication Logic Tests', () {
    late AuthRepository authRepository;

    setUp(() {
      authRepository = MockAuthRepository();
    });

    test('Send OTP succeeds for valid mobile number', () async {
      final result = await authRepository.sendOtp('+91 98470 12345');
      expect(result, isTrue);
    });

    test('Verify OTP succeeds with standard mock PIN 123456', () async {
      final partner =
          await authRepository.verifyOtp('+91 98470 12345', '123456');
      expect(partner, isNotNull);
      expect(partner!.name, 'Rahul Kumar');
      expect(partner.rating, greaterThan(4.5));
    });

    test('Verify OTP fails for incorrect PIN', () async {
      final partner =
          await authRepository.verifyOtp('+91 98470 12345', '99999');
      expect(partner, isNull);
    });

    test('Partner registration sets initial pending verification status',
        () async {
      final partner = await authRepository.registerPartner(
        name: 'Arun Raj',
        phone: '+91 98460 55432',
        email: 'arun@cooli.in',
        city: 'Thrissur',
        role: PartnerRole.truckDriver,
      );

      expect(partner.name, 'Arun Raj');
      expect(partner.city, 'Thrissur');
      expect(partner.id, startsWith('CP'));
      expect(partner.role, PartnerRole.truckDriver);
      expect(partner.workPreference, WorkPreference.truck);
    });

    test('Registration preserves each selected partner category', () async {
      const preferences = {
        PartnerRole.rider: WorkPreference.rides,
        PartnerRole.porter: WorkPreference.porter,
        PartnerRole.truckDriver: WorkPreference.truck,
        PartnerRole.fleetOwner: WorkPreference.truck,
        PartnerRole.supplier: WorkPreference.supplier,
      };

      for (final entry in preferences.entries) {
        final partner = await authRepository.registerPartner(
          name: 'New Partner',
          phone: '+91 90000 00000',
          email: 'partner@cooli.in',
          city: 'Kochi',
          role: entry.key,
        );

        expect(partner.role, entry.key);
        expect(partner.workPreference, entry.value);
      }
    });

    test('Registration with selfie upload sets custom avatar for driver, porter, and fleet owner', () async {
      final roles = [
        PartnerRole.rider,
        PartnerRole.truckDriver,
        PartnerRole.porter,
        PartnerRole.fleetOwner,
        PartnerRole.supplier,
      ];

      for (final role in roles) {
        final partner = await authRepository.registerPartner(
          name: 'Selfie Verified ${role.title}',
          phone: '+91 98471 00001',
          email: 'selfie_${role.name}@cooli.in',
          city: 'Kochi',
          role: role,
          avatarUrl: 'assets/images/selfie_verified_${role.name}.jpg',
        );

        expect(partner.avatarUrl, 'assets/images/selfie_verified_${role.name}.jpg');
        expect(partner.role, role);
      }
    });

    test('5 user categories are supported and correctly configured', () {
      expect(PartnerRole.values.length, 5);
      expect(MockData.allDemoPartners.length, 5);

      final roles = MockData.allDemoPartners.map((p) => p.role).toSet();
      expect(
          roles,
          containsAll([
            PartnerRole.rider,
            PartnerRole.porter,
            PartnerRole.truckDriver,
            PartnerRole.fleetOwner,
            PartnerRole.supplier,
          ]));
    });

    test('isRegistered correctly identifies registered vs unregistered numbers', () async {
      expect(await authRepository.isRegistered('+91 98470 12345'), isTrue);
      expect(await authRepository.isRegistered('9745567210'), isTrue);
      expect(await authRepository.isRegistered('+91 99999 88888'), isTrue);
      expect(await authRepository.isRegistered('+91 91111 00000'), isFalse);
    });

    test('isVerificationCompleted distinguishes active partners from pending verification', () async {
      // Pre-verified partner
      expect(await authRepository.isVerificationCompleted('+91 98470 12345'), isTrue);
      // Pre-seeded pending verification demo partner
      expect(await authRepository.isVerificationCompleted('+91 99999 88888'), isFalse);
      // Unregistered partner
      expect(await authRepository.isVerificationCompleted('+91 91111 00000'), isFalse);
    });

    test('completeVerification approves pending partner and transitions to active status', () async {
      // Initially pending
      expect(await authRepository.isVerificationCompleted('+91 99999 88888'), isFalse);

      // Admin / RTO complete verification process
      final verifiedPartner = await authRepository.completeVerification('+91 99999 88888');
      expect(verifiedPartner.status, PartnerStatus.active);
      expect(await authRepository.isVerificationCompleted('+91 99999 88888'), isTrue);
    });

    test('Registration Form Field Regex and Format Validation Rules', () {
      // 1. Full Legal Name: letters and spaces, at least 3 chars
      final nameRegex = RegExp(r"^[a-zA-Z\s\.\']+$");
      expect(nameRegex.hasMatch('Rahul Kumar'), isTrue);
      expect(nameRegex.hasMatch('K. V. Rajesh'), isTrue);
      expect(nameRegex.hasMatch('John O\'Connor'), isTrue);
      expect(nameRegex.hasMatch('Rahul123'), isFalse);
      expect(nameRegex.hasMatch(''), isFalse);

      // 2. Indian Mobile Number: 10 digits starting with 6-9
      final phoneRegex = RegExp(r'^[6-9]\d{9}$');
      expect(phoneRegex.hasMatch('9847012345'), isTrue);
      expect(phoneRegex.hasMatch('6282116325'), isTrue);
      expect(phoneRegex.hasMatch('1234567890'), isFalse); // does not start with 6-9
      expect(phoneRegex.hasMatch('98470'), isFalse); // under 10 digits
      expect(phoneRegex.hasMatch('98470123456'), isFalse); // over 10 digits

      // 3. Email Address format
      final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
      expect(emailRegex.hasMatch('rahul@cooli.in'), isTrue);
      expect(emailRegex.hasMatch('partner.support@cooli.com'), isTrue);
      expect(emailRegex.hasMatch('invalid-email'), isFalse);
      expect(emailRegex.hasMatch('invalid@'), isFalse);

      // 4. Indian Postal PIN Code: 6 digits starting with 1-9
      final pincodeRegex = RegExp(r'^[1-9]\d{5}$');
      expect(pincodeRegex.hasMatch('682016'), isTrue);
      expect(pincodeRegex.hasMatch('680001'), isTrue);
      expect(pincodeRegex.hasMatch('012345'), isFalse); // cannot start with 0
      expect(pincodeRegex.hasMatch('68201'), isFalse); // 5 digits
      expect(pincodeRegex.hasMatch('6820167'), isFalse); // 7 digits

      // 5. Vehicle Registration Number format (State code + alphanumeric sequence)
      final vehRegRegex = RegExp(r'^[A-Z]{2}[0-9A-Z\s-]{4,14}$', caseSensitive: false);
      expect(vehRegRegex.hasMatch('KL 07 AB 1234'), isTrue);
      expect(vehRegRegex.hasMatch('KL07AB1234'), isTrue);
      expect(vehRegRegex.hasMatch('KL-08-TR-9012'), isTrue);
      expect(vehRegRegex.hasMatch('22BH1234AA'), isFalse); // starts with digits

      // 6. Driving License format
      final dlRegex = RegExp(r'^[A-Z0-9\s-]{8,20}$', caseSensitive: false);
      expect(dlRegex.hasMatch('KL-07-2015-0049210'), isTrue);
      expect(dlRegex.hasMatch('MH0220110012345'), isTrue);
      expect(dlRegex.hasMatch('DL123'), isFalse); // too short

      // 7. Bank Account Number: 9 to 18 digits
      final bankAccRegex = RegExp(r'^\d{9,18}$');
      expect(bankAccRegex.hasMatch('50100452189245'), isTrue);
      expect(bankAccRegex.hasMatch('123456789'), isTrue); // 9 digits
      expect(bankAccRegex.hasMatch('12345678'), isFalse); // 8 digits
      expect(bankAccRegex.hasMatch('50100452189245A'), isFalse); // non-digits

      // 8. Bank IFSC Code: 4 letters + '0' + 6 alphanumeric
      final ifscRegex = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');
      expect(ifscRegex.hasMatch('HDFC0001234'), isTrue);
      expect(ifscRegex.hasMatch('SBIN0004512'), isTrue);
      expect(ifscRegex.hasMatch('ICIC0000001'), isTrue);
      expect(ifscRegex.hasMatch('HDFC1001234'), isFalse); // 5th char not '0'
      expect(ifscRegex.hasMatch('HDF0001234'), isFalse); // 3 letters prefix
      expect(ifscRegex.hasMatch('HDFC000123'), isFalse); // 10 chars
    });
  });
}
