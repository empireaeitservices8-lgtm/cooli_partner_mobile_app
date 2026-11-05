import 'package:flutter_test/flutter_test.dart';
import 'package:cooli_partner/models/models.dart';
import 'package:cooli_partner/services/mock_data.dart';
import 'package:cooli_partner/repositories/earnings_repository.dart';
import 'package:cooli_partner/repositories/vehicle_repository.dart';
import 'package:cooli_partner/repositories/document_repository.dart';

void main() {
  group('COOLI PARTNER - Earnings, Vehicles & Documents Tests', () {
    test('Earnings calculations and transactions integrity check', () async {
      final repo = MockEarningsRepository();
      final summary = await repo.getEarningsSummary();

      expect(summary.totalGross, greaterThan(summary.netEarnings));
      expect(summary.totalGross - summary.commissionDeducted + summary.bonuses, equals(summary.netEarnings));
      expect(summary.todayEarnings, 2450.0);
    });

    test('Add vehicle and switch active carrier vehicle', () async {
      final vehicleRepo = MockVehicleRepository();
      final initialVehicles = await vehicleRepo.getVehicles();
      expect(initialVehicles.length, greaterThanOrEqualTo(2));

      // Add 3rd vehicle
      final newVeh = Vehicle(
        id: 'veh-new-99',
        partnerId: 'CP10245',
        type: VehicleType.miniTruck,
        makeModel: 'Ashok Leyland Bada Dost',
        registrationNumber: 'KL 07 ZZ 9999',
        capacity: '2.0 Ton',
        fuelType: 'Diesel',
        verificationState: VehicleVerificationState.pending,
        rcNumber: 'KL07ZZ99991122',
        insuranceExpiry: DateTime(2028, 1, 1),
        fitnessExpiry: DateTime(2028, 1, 1),
      );

      await vehicleRepo.addVehicle(newVeh);
      final updated = await vehicleRepo.getVehicles();
      expect(updated.any((v) => v.id == 'veh-new-99'), isTrue);

      // Switch active vehicle
      await vehicleRepo.setActiveVehicle('veh-002');
      final active = await vehicleRepo.getActiveVehicle();
      expect(active!.id, 'veh-002');
    });

    test('List all vehicles registered under fleet owner and assign driver', () async {
      final vehicleRepo = MockVehicleRepository();
      final fleetOwnerVehicles = await vehicleRepo.getVehicles(partner: MockData.fleetOwnerPartner);

      // Verify all registered commercial fleet trucks are listed under Fleet Owner (trucks and containers only)
      expect(fleetOwnerVehicles.length, greaterThanOrEqualTo(5));
      expect(fleetOwnerVehicles.any((v) => v.type == VehicleType.heavyTruck), isTrue);
      expect(fleetOwnerVehicles.any((v) => v.type == VehicleType.container), isTrue);
      expect(fleetOwnerVehicles.every((v) => v.type == VehicleType.heavyTruck || v.type == VehicleType.container), isTrue);
      expect(fleetOwnerVehicles.any((v) => v.registrationNumber == 'KL 08 TR 9012'), isTrue);

      // Verify driver assignment on fleet vehicle
      final unassignedVeh = fleetOwnerVehicles.firstWhere(
        (v) => v.assignedDriverName == null,
        orElse: () => fleetOwnerVehicles.first,
      );

      final assigned = await vehicleRepo.assignDriverToVehicle(
        vehicleId: unassignedVeh.id,
        driverName: 'Sanjay Krishnan',
        driverPhone: '+91 98470 11223',
      );
      expect(assigned, isTrue);

      final updatedFleet = await vehicleRepo.getVehicles(partner: MockData.fleetOwnerPartner);
      final verifiedVeh = updatedFleet.firstWhere((v) => v.id == unassignedVeh.id);
      expect(verifiedVeh.assignedDriverName, 'Sanjay Krishnan');
      expect(verifiedVeh.assignedDriverPhone, '+91 98470 11223');
    });

    test('Delete vehicle from commercial truck fleet with verification', () async {
      final vehicleRepo = MockVehicleRepository();
      final initialFleet = await vehicleRepo.getVehicles(partner: MockData.fleetOwnerPartner);
      final initialCount = initialFleet.length;
      final targetVehicle = initialFleet.first;

      final success = await vehicleRepo.deleteVehicle(targetVehicle.id);
      expect(success, isTrue);

      final updatedFleet = await vehicleRepo.getVehicles(partner: MockData.fleetOwnerPartner);
      expect(updatedFleet.length, initialCount - 1);
      expect(updatedFleet.any((v) => v.id == targetVehicle.id), isFalse);
    });

    test('Document upload status is marked pending for audit', () async {
      final docRepo = MockDocumentRepository();
      final uploaded = await docRepo.uploadDocument(
        type: DocumentType.panCard,
        title: 'Permanent Account Number',
        documentNumber: 'ABCDE1234F',
      );

      expect(uploaded.status, DocumentStatus.pending);
      expect(uploaded.documentNumber, 'ABCDE1234F');
    });
  });
}
