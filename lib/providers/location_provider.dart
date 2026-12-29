import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../models/location_point.dart';
import '../models/partner.dart';
import 'app_providers.dart';
import 'partner_provider.dart';

class LocationState {
  final LocationPoint? currentLocation;
  final double heading;
  final bool hasPermission;
  final bool isLoading;
  final int recenterTick;

  const LocationState({
    this.currentLocation,
    this.heading = 0.0,
    this.hasPermission = false,
    this.isLoading = false,
    this.recenterTick = 0,
  });

  LocationState copyWith({
    LocationPoint? currentLocation,
    double? heading,
    bool? hasPermission,
    bool? isLoading,
    int? recenterTick,
  }) {
    return LocationState(
      currentLocation: currentLocation ?? this.currentLocation,
      heading: heading ?? this.heading,
      hasPermission: hasPermission ?? this.hasPermission,
      isLoading: isLoading ?? this.isLoading,
      recenterTick: recenterTick ?? this.recenterTick,
    );
  }
}

class LocationNotifier extends StateNotifier<LocationState> {
  final Ref ref;
  StreamSubscription<Position>? _positionSub;
  DateTime? _lastLocationSentAt;
  bool _isSendingLocation = false;

  LocationNotifier(this.ref) : super(const LocationState()) {
    _init();
  }

  LocationPoint _toLocationPoint(Position pos) {
    return LocationPoint(
      latitude: pos.latitude,
      longitude: pos.longitude,
      title: 'Your Location (Driver)',
      address:
          '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}',
    );
  }

  Future<void> _init() async {
    state = state.copyWith(isLoading: true);
    final service = ref.read(locationServiceProvider);
    final hasPerm = await service.ensurePermission();
    final pos = await service.getCurrentLocation();

    if (!mounted) return;
    state = state.copyWith(
      currentLocation: _toLocationPoint(pos),
      heading: pos.heading.isFinite && pos.heading >= 0
          ? pos.heading
          : state.heading,
      hasPermission: hasPerm,
      isLoading: false,
    );

    if (hasPerm) {
      _startStream();
    }
  }

  void _startStream() {
    _positionSub?.cancel();
    final service = ref.read(locationServiceProvider);
    _positionSub = service.locationStream().listen((pos) {
      if (!mounted) return;
      final point = _toLocationPoint(pos);
      state = state.copyWith(
        currentLocation: point,
        heading: pos.heading.isFinite && pos.heading >= 0
            ? pos.heading
            : state.heading,
        hasPermission: true,
      );
      final partner = ref.read(partnerNotifierProvider).partner;
      if (partner.isOnline && partner.role != PartnerRole.fleetOwner) {
        final now = DateTime.now();
        final elapsed = _lastLocationSentAt == null
            ? const Duration(seconds: 999)
            : now.difference(_lastLocationSentAt!);
        if (!_isSendingLocation && elapsed >= const Duration(seconds: 9)) {
          _isSendingLocation = true;
          _lastLocationSentAt = now;
          ref
              .read(driverApiRepositoryProvider)
              .updateLocation(lat: pos.latitude, lng: pos.longitude)
              .catchError((_) => false)
              .whenComplete(() => _isSendingLocation = false);
        }
      }
    }, onError: (_) {});
  }

  Future<void> refreshLocation() async {
    final service = ref.read(locationServiceProvider);
    final hasPerm = await service.ensurePermission();
    final pos = await service.getCurrentLocation();
    if (!mounted) return;
    state = state.copyWith(
      currentLocation: _toLocationPoint(pos),
      heading: pos.heading.isFinite && pos.heading >= 0
          ? pos.heading
          : state.heading,
      hasPermission: hasPerm,
      recenterTick: state.recenterTick + 1,
    );
    if (hasPerm && _positionSub == null) {
      _startStream();
    }
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    super.dispose();
  }
}

final locationNotifierProvider =
    StateNotifierProvider<LocationNotifier, LocationState>((ref) {
  return LocationNotifier(ref);
});
