import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../../models/location_point.dart';
import '../../providers/location_provider.dart';

/// PartnerMap: Interactive Google Map showing driver current location and user locations
class PartnerMap extends ConsumerStatefulWidget {
  final LocationPoint? pickup;
  final LocationPoint? destination;
  final LocationPoint? driverLocation;
  final double? distanceKm;
  final int? etaMinutes;
  final double height;
  final bool showControls;
  final double controlsBottomPadding;
  final EdgeInsets mapPadding;
  final bool showDriverBlueCircle;
  final bool routeFromPickupToDestination;
  final VoidCallback? onRecenter;

  const PartnerMap({
    super.key,
    this.pickup,
    this.destination,
    this.driverLocation,
    this.distanceKm,
    this.etaMinutes,
    this.height = 240,
    this.showControls = true,
    this.controlsBottomPadding = 12,
    this.mapPadding = EdgeInsets.zero,
    this.showDriverBlueCircle = false,
    this.routeFromPickupToDestination = false,
    this.onRecenter,
  });

  @override
  ConsumerState<PartnerMap> createState() => _PartnerMapState();
}

class _PartnerMapState extends ConsumerState<PartnerMap>
    with SingleTickerProviderStateMixin {
  static bool _googleRoutesDenied = false;
  static bool _googleLegacyDenied = false;

  late AnimationController _pulseController;
  GoogleMapController? _mapController;
  final Dio _directionsDio = Dio();
  List<LatLng> _routePoints = const [];
  LatLng? _resolvedPickupLatLng;
  String? _lastRouteKey;
  String? _inFlightRouteKey;
  bool _isFetchingRoute = false;
  BitmapDescriptor? _blueCircleIcon;

  bool get _isGoogleMapsSupported =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    if (widget.showDriverBlueCircle) {
      _loadBlueCircleIcon();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fetchDirectionsRoute();
    });
  }

  Future<void> _loadBlueCircleIcon() async {
    if (_blueCircleIcon != null) return;
    try {
      const double size = 64.0;
      const Offset center = Offset(size / 2, size / 2);
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      // Soft outer halo
      canvas.drawCircle(
        center,
        30,
        Paint()..color = AppColors.primaryBlue.withOpacity(0.22),
      );
      // White border ring
      canvas.drawCircle(
        center,
        20,
        Paint()..color = Colors.white,
      );
      // Solid blue core
      canvas.drawCircle(
        center,
        15,
        Paint()..color = AppColors.primaryBlue,
      );

      final image = await recorder.endRecording().toImage(
            size.toInt(),
            size.toInt(),
          );
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData != null && mounted) {
        setState(() {
          _blueCircleIcon = BitmapDescriptor.bytes(
            byteData.buffer.asUint8List(),
            width: 28,
            height: 28,
          );
        });
      }
    } catch (_) {}
  }

  @override
  void didUpdateWidget(covariant PartnerMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.showDriverBlueCircle && widget.showDriverBlueCircle) {
      _loadBlueCircleIcon();
    }
    final pickupChanged =
        oldWidget.pickup?.latitude != widget.pickup?.latitude ||
            oldWidget.pickup?.longitude != widget.pickup?.longitude;
    final destChanged =
        oldWidget.destination?.latitude != widget.destination?.latitude ||
            oldWidget.destination?.longitude != widget.destination?.longitude;
    final driverChanged =
        oldWidget.driverLocation?.latitude != widget.driverLocation?.latitude ||
            oldWidget.driverLocation?.longitude !=
                widget.driverLocation?.longitude;
    final routeModeChanged = oldWidget.routeFromPickupToDestination !=
        widget.routeFromPickupToDestination;

    if (pickupChanged) {
      _resolvedPickupLatLng = null;
      _routePoints = const [];
      _lastRouteKey = null;
    } else if (destChanged || routeModeChanged) {
      _routePoints = const [];
      _lastRouteKey = null;
    }

    if (pickupChanged || destChanged || driverChanged || routeModeChanged) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _fetchDirectionsRoute();
        _fitCameraToMarkers();
      });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _mapController?.dispose();
    _mapController = null;
    super.dispose();
  }

  LocationPoint? _effectiveDriverLocation(LocationState locationState) {
    return widget.driverLocation ?? locationState.currentLocation;
  }

  bool _isMissingPickupPlaceholder(LocationPoint p) {
    final isFallbackCoords = (p.latitude - 12.9716).abs() < 0.0001 &&
        (p.longitude - 77.5946).abs() < 0.0001;
    if (!isFallbackCoords) return false;
    final addr = p.address.trim().toLowerCase();
    return addr.isNotEmpty &&
        addr != 'pickup location' &&
        addr != 'pickup point' &&
        !addr.contains('bengaluru') &&
        !addr.contains('bangalore');
  }

  LatLng _effectivePickupLatLng(LocationPoint p) {
    if (_resolvedPickupLatLng != null) return _resolvedPickupLatLng!;
    return LatLng(p.latitude, p.longitude);
  }

  List<LatLng> _allPoints(LocationPoint? driver) {
    final pts = <LatLng>[];
    if (driver != null) {
      pts.add(LatLng(driver.latitude, driver.longitude));
    }
    if (widget.pickup != null) {
      pts.add(_effectivePickupLatLng(widget.pickup!));
    }
    if (widget.destination != null) {
      pts.add(
          LatLng(widget.destination!.latitude, widget.destination!.longitude));
    }
    return pts;
  }

  List<LatLng> _routeEndpointPoints(LocationPoint? driver) {
    if (widget.routeFromPickupToDestination &&
        widget.pickup != null &&
        widget.destination != null) {
      return [
        _effectivePickupLatLng(widget.pickup!),
        LatLng(widget.destination!.latitude, widget.destination!.longitude),
      ];
    }
    return _allPoints(driver);
  }

  Future<void> _fitCameraToMarkers({bool allowRetry = true}) async {
    final controller = _mapController;
    if (controller == null) return;

    final locationState = ref.read(locationNotifierProvider);
    final driver = _effectiveDriverLocation(locationState);
    final markerPts = (widget.routeFromPickupToDestination &&
            widget.pickup != null &&
            widget.destination != null)
        ? _routeEndpointPoints(driver)
        : _allPoints(driver);
    if (markerPts.isEmpty) return;

    final pts = <LatLng>[...markerPts, ..._routePoints];

    try {
      if (pts.length == 1) {
        await controller.animateCamera(
          CameraUpdate.newLatLngZoom(pts.first, 15.0),
        );
        return;
      }

      double minLat = pts.first.latitude;
      double maxLat = pts.first.latitude;
      double minLng = pts.first.longitude;
      double maxLng = pts.first.longitude;

      for (final p in pts.skip(1)) {
        minLat = math.min(minLat, p.latitude);
        maxLat = math.max(maxLat, p.latitude);
        minLng = math.min(minLng, p.longitude);
        maxLng = math.max(maxLng, p.longitude);
      }

      if ((maxLat - minLat).abs() < 0.0001 &&
          (maxLng - minLng).abs() < 0.0001) {
        await controller.animateCamera(
          CameraUpdate.newLatLngZoom(LatLng(minLat, minLng), 15.0),
        );
        return;
      }

      await controller.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(minLat, minLng),
            northeast: LatLng(maxLat, maxLng),
          ),
          56,
        ),
      );
    } catch (_) {
      if (allowRetry && mounted) {
        Future.delayed(const Duration(milliseconds: 350), () {
          if (mounted) _fitCameraToMarkers(allowRetry: false);
        });
      }
    }
  }

  Set<Marker> _buildMarkers(LocationPoint? driver) {
    final markers = <Marker>{};

    if (driver != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('driver_location'),
          position: LatLng(driver.latitude, driver.longitude),
          icon: widget.showDriverBlueCircle
              ? (_blueCircleIcon ??
                  BitmapDescriptor.defaultMarkerWithHue(
                      BitmapDescriptor.hueBlue))
              : BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueAzure),
          anchor: widget.showDriverBlueCircle
              ? const Offset(0.5, 0.5)
              : const Offset(0.5, 1.0),
          flat: widget.showDriverBlueCircle,
          infoWindow: InfoWindow(
            title: driver.title.isNotEmpty
                ? driver.title
                : 'Your Location (Driver)',
            snippet: driver.address.isNotEmpty
                ? driver.address
                : '${driver.latitude.toStringAsFixed(5)}, ${driver.longitude.toStringAsFixed(5)}',
          ),
        ),
      );
    }

    if (widget.pickup != null) {
      final p = widget.pickup!;
      markers.add(
        Marker(
          markerId: const MarkerId('user_pickup'),
          position: _effectivePickupLatLng(p),
          icon:
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          infoWindow: InfoWindow(
            title: 'User Pickup: ${p.title.split(',').first}',
            snippet: p.address,
          ),
        ),
      );
    }

    if (widget.destination != null) {
      final d = widget.destination!;
      markers.add(
        Marker(
          markerId: const MarkerId('user_destination'),
          position: LatLng(d.latitude, d.longitude),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: InfoWindow(
            title: 'Destination: ${d.title.split(',').first}',
            snippet: d.address,
          ),
        ),
      );
    }

    return markers;
  }

  Set<Circle> _buildCircles(LocationPoint? driver) {
    if (!widget.showDriverBlueCircle || driver == null) {
      return const {};
    }
    return {
      Circle(
        circleId: const CircleId('driver_blue_circle'),
        center: LatLng(driver.latitude, driver.longitude),
        radius: 40,
        fillColor: AppColors.primaryBlue.withOpacity(0.18),
        strokeColor: AppColors.primaryBlue.withOpacity(0.55),
        strokeWidth: 2,
      ),
    };
  }

  String _routeKeyFor(List<LatLng> pts) {
    return pts
        .map((p) =>
            '${p.latitude.toStringAsFixed(4)},${p.longitude.toStringAsFixed(4)}')
        .join('->');
  }

  Future<({List<LatLng> points, LatLng? geocodedPickup})?> _tryGoogleRoutesV2(
    List<LatLng> pts, {
    String? pickupAddressFallback,
  }) async {
    if (_googleRoutesDenied) return null;
    try {
      final origin = pts.first;
      final destination = pts.last;
      final body = <String, dynamic>{
        'origin': {
          'location': {
            'latLng': {
              'latitude': origin.latitude,
              'longitude': origin.longitude,
            },
          },
        },
        'destination': pickupAddressFallback != null
            ? {'address': pickupAddressFallback}
            : {
                'location': {
                  'latLng': {
                    'latitude': destination.latitude,
                    'longitude': destination.longitude,
                  },
                },
              },
        'travelMode': 'DRIVE',
        'polylineQuality': 'HIGH_QUALITY',
      };
      if (pts.length > 2) {
        body['intermediates'] = [
          {
            'location': {
              'latLng': {
                'latitude': pts[1].latitude,
                'longitude': pts[1].longitude,
              },
            },
          },
        ];
      }

      final response = await _directionsDio.post<Map<String, dynamic>>(
        'https://routes.googleapis.com/directions/v2:computeRoutes',
        data: body,
        options: Options(
          headers: {
            'X-Goog-Api-Key': AppConstants.googleMapsApiKey,
            'X-Goog-FieldMask':
                'routes.polyline.encodedPolyline,routes.legs.endLocation',
          },
          receiveTimeout: const Duration(seconds: 5),
          sendTimeout: const Duration(seconds: 5),
        ),
      );
      final data = response.data;
      final routes = data?['routes'] as List<dynamic>?;
      if (routes == null || routes.isEmpty) return null;

      final firstRoute = routes.first as Map<String, dynamic>;
      LatLng? geocodedPickup;
      if (pickupAddressFallback != null) {
        final legs = firstRoute['legs'] as List<dynamic>?;
        final endLoc = legs != null && legs.isNotEmpty
            ? ((legs.first as Map<String, dynamic>)['endLocation']
                as Map<String, dynamic>?)
            : null;
        final latLng = endLoc?['latLng'] as Map<String, dynamic>?;
        final eLat = (latLng?['latitude'] as num?)?.toDouble();
        final eLng = (latLng?['longitude'] as num?)?.toDouble();
        if (eLat != null && eLng != null) {
          geocodedPickup = LatLng(eLat, eLng);
        }
      }

      final poly = firstRoute['polyline'] as Map<String, dynamic>?;
      final encoded = poly?['encodedPolyline'] as String?;
      if (encoded != null && encoded.isNotEmpty) {
        final decoded = _decodePolyline(encoded);
        if (decoded.length >= 2) {
          return (points: decoded, geocodedPickup: geocodedPickup);
        }
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 403 || e.response?.statusCode == 401) {
        _googleRoutesDenied = true;
      }
    } catch (_) {}
    return null;
  }

  Future<({List<LatLng> points, LatLng? geocodedPickup})?>
      _tryLegacyGoogleDirections(
    List<LatLng> pts, {
    String? pickupAddressFallback,
  }) async {
    if (_googleLegacyDenied) return null;
    try {
      final origin = pts.first;
      final destination = pts.last;
      final queryParams = <String, dynamic>{
        'origin': '${origin.latitude},${origin.longitude}',
        'destination': pickupAddressFallback ??
            '${destination.latitude},${destination.longitude}',
        'mode': 'driving',
        'key': AppConstants.googleMapsApiKey,
      };
      if (pts.length > 2) {
        queryParams['waypoints'] = '${pts[1].latitude},${pts[1].longitude}';
      }

      final response = await _directionsDio.get<Map<String, dynamic>>(
        'https://maps.googleapis.com/maps/api/directions/json',
        queryParameters: queryParams,
        options: Options(
          receiveTimeout: const Duration(seconds: 5),
          sendTimeout: const Duration(seconds: 5),
        ),
      );

      final data = response.data;
      if (data == null) return null;
      if (data['status'] == 'REQUEST_DENIED') {
        _googleLegacyDenied = true;
        return null;
      }
      if (data['status'] != 'OK') return null;

      final routes = data['routes'] as List<dynamic>?;
      if (routes == null || routes.isEmpty) return null;

      final firstRoute = routes.first as Map<String, dynamic>;
      LatLng? geocodedPickup;
      if (pickupAddressFallback != null) {
        final legs = firstRoute['legs'] as List<dynamic>?;
        if (legs != null && legs.isNotEmpty) {
          final endLoc = (legs.first as Map<String, dynamic>)['end_location']
              as Map<String, dynamic>?;
          final eLat = (endLoc?['lat'] as num?)?.toDouble();
          final eLng = (endLoc?['lng'] as num?)?.toDouble();
          if (eLat != null && eLng != null) {
            geocodedPickup = LatLng(eLat, eLng);
          }
        }
      }

      final overview = firstRoute['overview_polyline'] as Map<String, dynamic>?;
      final encoded = overview?['points'] as String?;
      if (encoded != null && encoded.isNotEmpty) {
        final decoded = _decodePolyline(encoded);
        if (decoded.length >= 2) {
          return (points: decoded, geocodedPickup: geocodedPickup);
        }
      }
    } catch (_) {}
    return null;
  }

  List<LatLng> _parseGeoJsonLineString(dynamic geometry) {
    if (geometry is! Map) return const [];
    final coords = geometry['coordinates'];
    if (coords is! List) return const [];
    final points = <LatLng>[];
    for (final item in coords) {
      if (item is List && item.length >= 2) {
        final lng = (item[0] as num?)?.toDouble();
        final lat = (item[1] as num?)?.toDouble();
        if (lat != null && lng != null) {
          points.add(LatLng(lat, lng));
        }
      }
    }
    return points;
  }

  Future<({List<LatLng> points, LatLng? geocodedPickup})?> _tryOsrmRoute(
    List<LatLng> pts, {
    String? pickupAddressFallback,
  }) async {
    final routePts = List<LatLng>.from(pts);
    LatLng? geocodedPickup;
    final headers = kIsWeb
        ? null
        : <String, dynamic>{'User-Agent': 'CooliPartnerApp/1.0'};

    if (pickupAddressFallback != null && routePts.length >= 2) {
      try {
        final geoRes = await _directionsDio.get<List<dynamic>>(
          'https://nominatim.openstreetmap.org/search',
          queryParameters: {
            'q': pickupAddressFallback,
            'format': 'json',
            'limit': 1,
          },
          options: Options(
            headers: headers,
            receiveTimeout: const Duration(seconds: 6),
          ),
        );
        final hits = geoRes.data;
        if (hits != null && hits.isNotEmpty) {
          final firstHit = hits.first as Map<String, dynamic>;
          final gLat = double.tryParse(firstHit['lat']?.toString() ?? '');
          final gLng = double.tryParse(firstHit['lon']?.toString() ?? '');
          if (gLat != null && gLng != null) {
            geocodedPickup = LatLng(gLat, gLng);
            routePts[1] = geocodedPickup;
          }
        }
      } catch (_) {}
    }

    final coordPath =
        routePts.map((p) => '${p.longitude},${p.latitude}').join(';');
    final endpoints = [
      'https://router.project-osrm.org/route/v1/driving/$coordPath',
      'https://routing.openstreetmap.de/routed-car/route/v1/driving/$coordPath',
    ];

    for (final url in endpoints) {
      try {
        final response = await _directionsDio.get<Map<String, dynamic>>(
          url,
          queryParameters: const {
            'overview': 'full',
            'geometries': 'geojson',
          },
          options: Options(
            headers: headers,
            receiveTimeout: const Duration(seconds: 8),
            sendTimeout: const Duration(seconds: 8),
          ),
        );

        final data = response.data;
        if (data == null || data['code'] != 'Ok') continue;
        final routes = data['routes'] as List<dynamic>?;
        if (routes == null || routes.isEmpty) continue;

        final firstRoute = routes.first as Map<String, dynamic>;
        final geoPoints = _parseGeoJsonLineString(firstRoute['geometry']);
        if (geoPoints.length >= 2) {
          return (points: geoPoints, geocodedPickup: geocodedPickup);
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Road route error ($url): $e');
        }
      }
    }
    return null;
  }

  Future<void> _fetchDirectionsRoute() async {
    if (!mounted) return;
    final locationState = ref.read(locationNotifierProvider);
    final driver = _effectiveDriverLocation(locationState);
    final pts = _routeEndpointPoints(driver);

    if (pts.length < 2) {
      if (_routePoints.isNotEmpty ||
          _lastRouteKey != null ||
          _isFetchingRoute) {
        setState(() {
          _routePoints = const [];
          _lastRouteKey = null;
          _inFlightRouteKey = null;
          _isFetchingRoute = false;
        });
      }
      return;
    }

    final routeKey = _routeKeyFor(pts);
    if (routeKey == _lastRouteKey && _routePoints.length >= 2) return;
    if (routeKey == _inFlightRouteKey && _isFetchingRoute) return;

    setState(() {
      _inFlightRouteKey = routeKey;
      _isFetchingRoute = true;
    });

    final usePickupAddress = widget.pickup != null &&
        widget.destination == null &&
        _resolvedPickupLatLng == null &&
        _isMissingPickupPlaceholder(widget.pickup!);
    final pickupAddress = usePickupAddress ? widget.pickup!.address : null;

    final result = await _tryGoogleRoutesV2(
          pts,
          pickupAddressFallback: pickupAddress,
        ) ??
        await _tryLegacyGoogleDirections(
          pts,
          pickupAddressFallback: pickupAddress,
        ) ??
        await _tryOsrmRoute(
          pts,
          pickupAddressFallback: pickupAddress,
        );

    if (!mounted || _inFlightRouteKey != routeKey) return;

    if (result != null && result.points.length >= 2) {
      setState(() {
        _routePoints = result.points;
        if (result.geocodedPickup != null) {
          _resolvedPickupLatLng = result.geocodedPickup;
        }
        _lastRouteKey = _routeKeyFor(_routeEndpointPoints(driver));
        _inFlightRouteKey = null;
        _isFetchingRoute = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fitCameraToMarkers();
      });
      return;
    }

    setState(() {
      _routePoints = const [];
      _lastRouteKey = null;
      _inFlightRouteKey = null;
      _isFetchingRoute = false;
    });
  }

  List<LatLng> _decodePolyline(String encoded) {
    final points = <LatLng>[];
    int index = 0;
    int lat = 0;
    int lng = 0;

    while (index < encoded.length) {
      int b;
      int shift = 0;
      int result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20 && index < encoded.length);
      final dlat = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20 && index < encoded.length);
      final dlng = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      lng += dlng;

      points.add(LatLng(lat / 1e5, lng / 1e5));
    }

    return points;
  }

  Set<Polyline> _buildPolylines(LocationPoint? driver) {
    final fallbackPts = _routeEndpointPoints(driver);
    if (fallbackPts.length < 2) return const {};

    if (_routePoints.length >= 2) {
      final roadId =
          'road_route_${_routePoints.length}_${_routePoints.first.latitude.toStringAsFixed(4)}_${_routePoints.last.latitude.toStringAsFixed(4)}';
      return {
        Polyline(
          polylineId: PolylineId(roadId),
          points: _routePoints,
          color: AppColors.primaryBlue,
          width: 5,
          jointType: JointType.round,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
        ),
      };
    }

    if (_isFetchingRoute) {
      return const {};
    }

    return {
      Polyline(
        polylineId: const PolylineId('fallback_route'),
        points: fallbackPts,
        color: AppColors.primaryBlue,
        width: 4,
        patterns: [PatternItem.dash(16), PatternItem.gap(10)],
        jointType: JointType.round,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
      ),
    };
  }

  void _handleRecenter() {
    ref.read(locationNotifierProvider.notifier).refreshLocation();
    _fitCameraToMarkers();
    widget.onRecenter?.call();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<LocationState>(locationNotifierProvider, (prev, next) {
      final gotInitial =
          prev?.currentLocation == null && next.currentLocation != null;
      final locationMoved = prev?.currentLocation?.latitude !=
              next.currentLocation?.latitude ||
          prev?.currentLocation?.longitude !=
              next.currentLocation?.longitude;
      final recenterRequested = prev?.recenterTick != next.recenterTick;
      if (gotInitial || locationMoved) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _fetchDirectionsRoute();
        });
      }
      if (gotInitial || recenterRequested || (locationMoved && widget.showDriverBlueCircle)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _fitCameraToMarkers();
        });
      }
    });

    final locationState = ref.watch(locationNotifierProvider);
    final driver = _effectiveDriverLocation(locationState);
    final initialTarget = driver != null
        ? LatLng(driver.latitude, driver.longitude)
        : (widget.pickup != null
            ? LatLng(widget.pickup!.latitude, widget.pickup!.longitude)
            : const LatLng(
                AppConstants.defaultLatitude, AppConstants.defaultLongitude));

    return Container(
      height: widget.height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFE8EEF5),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.softShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
          if (_isGoogleMapsSupported)
            Positioned.fill(
              child: GoogleMap(
                padding: widget.mapPadding,
                initialCameraPosition: CameraPosition(
                  target: initialTarget,
                  zoom: 14.5,
                ),
                myLocationEnabled:
                    !widget.showDriverBlueCircle && locationState.hasPermission,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                mapToolbarEnabled: false,
                compassEnabled: false,
                markers: _buildMarkers(driver),
                circles: _buildCircles(driver),
                polylines: _buildPolylines(driver),
                gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                  Factory<OneSequenceGestureRecognizer>(
                    () => EagerGestureRecognizer(),
                  ),
                },
                onMapCreated: (controller) {
                  _mapController = controller;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    _fetchDirectionsRoute();
                    _fitCameraToMarkers();
                  });
                  Future.delayed(const Duration(milliseconds: 350), () {
                    if (mounted) _fitCameraToMarkers();
                  });
                },
              ),
            )
          else ...[
            // Vector fallback for desktop environments without native Google Maps
            CustomPaint(
              size: Size(double.infinity, widget.height),
              painter: _RoadsSimulationPainter(),
            ),
            Positioned.fill(
              child: CustomPaint(
                painter: _RouteSimulationPainter(
                  hasPickup: widget.pickup != null,
                  hasDrop: widget.destination != null,
                ),
              ),
            ),
            Positioned(
              left: 50,
              top: widget.height * 0.45,
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 32 + (_pulseController.value * 20),
                        height: 32 + (_pulseController.value * 20),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primaryBlue
                              .withOpacity(1 - _pulseController.value),
                        ),
                      ),
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: AppColors.softShadow,
                        ),
                        child: const Center(
                          child: Icon(Icons.navigation_rounded,
                              color: Colors.white, size: 14),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            if (widget.pickup != null)
              Positioned(
                left: 110,
                top: widget.height * 0.28,
                child: _buildMarker(
                  title: widget.pickup!.title.split(',').first,
                  color: AppColors.success,
                  icon: Icons.trip_origin_rounded,
                ),
              ),
            if (widget.destination != null)
              Positioned(
                right: 40,
                bottom: widget.height * 0.25,
                child: _buildMarker(
                  title: widget.destination!.title.split(',').first,
                  color: AppColors.error,
                  icon: Icons.location_on_rounded,
                ),
              ),
          ],

          // Floating Route Info Pill (ETA & Distance)
          if (widget.distanceKm != null || widget.etaMinutes != null)
            Positioned(
              top: 14,
              left: 14,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.95),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: AppColors.softShadow,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.directions_car_rounded,
                        size: 16, color: AppColors.primaryBlue),
                    const SizedBox(width: 6),
                    if (widget.distanceKm != null)
                      Text(
                        '${widget.distanceKm!.toStringAsFixed(1)} km',
                        style: AppTextStyles.captionBold
                            .copyWith(color: AppColors.textPrimary),
                      ),
                    if (widget.distanceKm != null && widget.etaMinutes != null)
                      const Text(' · ',
                          style: TextStyle(color: AppColors.textSecondary)),
                    if (widget.etaMinutes != null)
                      Text(
                        '${widget.etaMinutes} min',
                        style: AppTextStyles.captionBold
                            .copyWith(color: AppColors.primaryBlue),
                      ),
                  ],
                ),
              ),
            ),

          // Re-center & GPS Control
          if (widget.showControls)
            Positioned(
              bottom: widget.controlsBottomPadding,
              right: 12,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: AppColors.softShadow,
                ),
                child: IconButton(
                  icon: const Icon(Icons.my_location_rounded,
                      size: 20, color: AppColors.primaryBlue),
                  onPressed: _handleRecenter,
                ),
              ),
            ),

          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.cardBorder, width: 1.2),
                ),
              ),
            ),
          ),
        ],
        ),
      ),
    );
  }

  Widget _buildMarker({
    required String title,
    required Color color,
    required IconData icon,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: AppColors.softShadow,
          ),
          child: Text(
            title,
            style: AppTextStyles.captionBold
                .copyWith(fontSize: 10, color: AppColors.textPrimary),
          ),
        ),
        const SizedBox(height: 2),
        Icon(icon, color: color, size: 22),
      ],
    );
  }
}

class _RoadsSimulationPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFFF1F5F9);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 14
      ..style = PaintingStyle.stroke;

    final roadBorderPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 16
      ..style = PaintingStyle.stroke;

    // Arterial road 1
    final path1 = Path();
    path1.moveTo(0, size.height * 0.7);
    path1.cubicTo(
      size.width * 0.3,
      size.height * 0.8,
      size.width * 0.6,
      size.height * 0.3,
      size.width,
      size.height * 0.4,
    );

    // Cross highway 2
    final path2 = Path();
    path2.moveTo(size.width * 0.25, 0);
    path2.cubicTo(
      size.width * 0.35,
      size.height * 0.5,
      size.width * 0.7,
      size.height * 0.6,
      size.width * 0.85,
      size.height,
    );

    canvas.drawPath(path1, roadBorderPaint);
    canvas.drawPath(path1, roadPaint);

    canvas.drawPath(path2, roadBorderPaint);
    canvas.drawPath(path2, roadPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RouteSimulationPainter extends CustomPainter {
  final bool hasPickup;
  final bool hasDrop;

  _RouteSimulationPainter({required this.hasPickup, required this.hasDrop});

  @override
  void paint(Canvas canvas, Size size) {
    if (!hasPickup && !hasDrop) return;

    final routePaint = Paint()
      ..color = AppColors.primaryBlue
      ..strokeWidth = 4.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(60, size.height * 0.47);
    path.quadraticBezierTo(
      size.width * 0.38,
      size.height * 0.25,
      130,
      size.height * 0.35,
    );
    path.cubicTo(
      size.width * 0.55,
      size.height * 0.42,
      size.width * 0.7,
      size.height * 0.6,
      size.width - 60,
      size.height * 0.72,
    );

    canvas.drawPath(path, routePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
