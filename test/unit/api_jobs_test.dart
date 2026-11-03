import 'package:flutter_test/flutter_test.dart';
import 'package:cooli_partner/core/network/dio_client.dart';
import 'package:cooli_partner/models/models.dart';
import 'package:cooli_partner/repositories/api/driver_api_repository.dart';
import 'package:cooli_partner/repositories/job_repository.dart';
import 'package:cooli_partner/repositories/truck_repository.dart';

void main() {
  group('Live API Bookings Integration Tests', () {
    late DriverApiRepository apiRepo;
    late ApiJobRepository jobRepo;

    setUp(() {
      final client = DioClient();
      apiRepo = DriverApiRepositoryImpl(client: client);
      jobRepo = ApiJobRepository(apiRepo);
    });

    test('getRiderBookings fetches real live rider booking (ID 63 edapally -> Fort kochi)', () async {
      final riderJobs = await jobRepo.getAvailableJobs(filterType: JobType.ride);
      expect(riderJobs, isNotEmpty);
      final job63 = riderJobs.firstWhere((j) => j.id == '63');
      expect(job63.type, equals(JobType.ride));
      expect(job63.pickup.address.toLowerCase(), contains('edapally'));
      expect(job63.destination.address.toLowerCase(), contains('fort kochi'));
      expect(job63.customerName, equals('son'));
      expect(job63.customerPhone, equals('+916282116325'));
    });

    test('getParcelBookings fetches real live parcel bookings (ID 64, 65)', () async {
      final parcelJobs = await jobRepo.getAvailableJobs(filterType: JobType.porter);
      expect(parcelJobs, isNotEmpty);
      final job64 = parcelJobs.where((j) => j.id == '64' || j.id == '65').toList();
      expect(job64, isNotEmpty);
      expect(job64.first.type, equals(JobType.porter));
      expect(job64.first.customerName, equals('John Smith'));
      expect(job64.first.customerPhone, equals('+919876543210'));
    });

    test('getTruckBookings fetches real live truck booking (ID 66 Kochi -> Calicut)', () async {
      final truckJobs = await jobRepo.getAvailableJobs(filterType: JobType.truck);
      expect(truckJobs, isNotEmpty);
      final job66 = truckJobs.firstWhere((j) => j.id == '66');
      expect(job66.type, equals(JobType.truck));
      expect(job66.pickup.address.toLowerCase(), contains('kochi'));
      expect(job66.destination.address.toLowerCase(), contains('calicut'));
      expect(job66.grossFare, equals(20000.0));
      expect(job66.customerName, equals('John'));
      expect(job66.customerPhone, equals('+919876543210'));
      expect(job66.packageDetails, contains('Construction Material'));
      expect(job66.instructions, contains('Handle with care'));
    });

    test('ApiTruckRepository fetches real live truck load from /api/truck-bookings/', () async {
      final truckRepo = ApiTruckRepository(apiRepo);
      final loads = await truckRepo.getAvailableLoads();
      expect(loads, isNotEmpty);
      final load66 = loads.firstWhere((l) => l.id == '66');
      expect(load66.material, equals('Construction Material'));
      expect(load66.pickup.title, equals('Kochi'));
      expect(load66.destination.title, equals('Calicut'));
      expect(load66.customerOfferedPrice, equals(20000.0));
      expect(load66.distanceKm, equals(180.5));
      expect(load66.shipperName, equals('John'));
      expect(load66.shipperPhone, equals('+919876543210'));
      expect(load66.vehicleRequired, equals('Open Body 10-20T'));
      expect(load66.weightDescription, equals('15.0 Ton'));
      expect(load66.loadingType, contains('Loading & Unloading'));
      expect(load66.notes, contains('Call before arrival'));
    });
  });
}
