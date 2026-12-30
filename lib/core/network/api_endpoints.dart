class ApiEndpoints {
  // Base URL
  static const String baseUrl = 'https://cooliedriver.pythonanywhere.com';

  /// Resolves a backend image/media path or URL into a loadable network URL.
  /// Returns empty string when null, blank, or a static placeholder asset.
  static String resolveMediaUrl(String? rawUrl) {
    final trimmed = rawUrl?.trim() ?? '';
    if (trimmed.isEmpty ||
        trimmed.toLowerCase() == 'null' ||
        trimmed == 'assets/images/driver_avatar.jpg') {
      return '';
    }
    if (trimmed.startsWith('http://') ||
        trimmed.startsWith('https://') ||
        trimmed.startsWith('data:image/')) {
      return trimmed;
    }
    if (trimmed.startsWith('/')) {
      return '$baseUrl$trimmed';
    }
    if (!trimmed.startsWith('assets/')) {
      return '$baseUrl/$trimmed';
    }
    return '';
  }

  // Query Helpers
  static String _driverQueryEndpoint(String path, {dynamic driverId}) =>
      _queryEndpoint(path, 'driver_id', id: driverId);

  static String _queryEndpoint(String path, String paramName, {dynamic id}) {
    final idStr = id?.toString().trim() ?? '';
    if (idStr.isEmpty) return path;
    return '$path?$paramName=${Uri.encodeQueryComponent(idStr)}';
  }

  // Authentication & Admin
  static const String registerDriver = '/api/register/driver/';
  static const String sendOtp = '/api/send-otp/';
  static const String verifyOtp = '/api/verify-otp/';
  static const String updateFcmToken = '/api/auth/update-fcm-token/';
  static const String driverRideCancel = '/api/driver/ride/cancel/';
  static const String driverGoodsCancel = '/api/driver/goods/cancel/';
  static const String checkApprovalStatus = '/api/check-approval-status/';
  static const String refreshToken = '/api/token/refresh/';
  static String approveDriver(dynamic driverId) =>
      '/api/admin/drivers/$driverId/approve/';
  static String rejectDriver(dynamic driverId) =>
      '/api/admin/drivers/$driverId/reject/';

  // Driver
  static const String drivers = '/api/drivers/';
  static String driverById(dynamic id) => '/api/drivers/$id/';
  static String deleteDriverProfile(dynamic id) =>
      '/api/driver/profile/delete/$id/';
  static const String updateLocation = '/api/drivers/update_location/';
  static const String toggleOnline = '/api/drivers/toggle_online/';
  static const String driverDashboard = '/api/drivers/dashboard/';
  static String matchDrivers(dynamic bookingId) =>
      '/api/drivers/match_drivers/?booking_id=$bookingId';

  // Shared Vehicles
  static const String vehicles = '/api/vehicles/';
  static const String addRentalVehicle = '/api/vehicles/add/';
  static const String rentalVehicles = '/api/rental/vehicles/';
  static String rentalVehicleById(dynamic id) => '/api/rental/vehicles/$id/';

  static String vehicleById(dynamic id) => '/api/vehicles/$id/';
  static String updateVehicleStatus(dynamic id) =>
      '/api/vehicles/$id/update_status/';

  // Shared Booking Management
  static const String pendingBookings = '/api/bookings/pending_requests/';
  static const String pendingDriverBookings = '/api/driver/pending-bookings/';
  static const String pendingDriverRequests = '/api/driver/requests/pending/';
  static const String riderPendingRequests = '/api/rider-bookings/pending_requests/';
  static const String bookings = '/api/bookings/';
  static String bookingById(dynamic id) => '/api/bookings/$id/';
  static String riderBookingStatus(dynamic id) =>
      '/api/rider-bookings/$id/status/';
  static String parcelBookingStatus(dynamic id) =>
      '/api/parcel-bookings/$id/status/';
  static String bookingStatus(dynamic id) => '/api/bookings/$id/status/';
  static const String driverAcceptRequest = '/api/driver/request/accept/';
  static String acceptBooking(dynamic id) => '/api/bookings/$id/accept/';
  static String rejectBooking(dynamic id) => '/api/bookings/$id/reject/';
  static String updateBookingStatus(dynamic id) =>
      '/api/bookings/$id/update_status/';
  static String verifyBookingOtp(dynamic id) => '/api/bookings/$id/verify-otp/';
  static String completeBooking(dynamic id) => '/api/bookings/$id/complete/';
  static String bookingPaymentQr(dynamic id, {String upiId = ''}) =>
      '/api/bookings/$id/payment-qr/?upi_id=${Uri.encodeQueryComponent(upiId)}';
  static String cancelBooking(dynamic id) => '/api/bookings/$id/cancel/';
  static String cancelGoodsBooking(dynamic id) =>
      'https://coolie.pythonanywhere.com/api/goods/bookings/$id/cancel/';

  // Shared Trip Management
  static const String trips = '/api/trips/';
  static String tripById(dynamic id) => '/api/trips/$id/';
  static String updateTripStatus(dynamic id) => '/api/trips/$id/update_status/';
  static String uploadPod(dynamic id) => '/api/trips/$id/upload_pod/';

  // Shared Earnings & Wallet
  static const String earnings = '/api/earnings/';
  static const String earningsSummary = '/api/earnings/summary/';
  static const String myWallet = '/api/wallets/my_wallet/';
  static const String withdrawWallet = '/api/wallets/withdraw/';
  static const String walletTransactions = '/api/wallet-transactions/';

  // Notifications
  static const String notifications = '/api/notifications/';
  static String markNotificationRead(dynamic id) =>
      '/api/notifications/$id/mark_read/';
  static const String markAllNotificationsRead =
      '/api/notifications/mark_all_read/';

  // Shared Support Tickets & Ratings
  static const String supportTickets = '/api/support-tickets/';
  static String supportTicketById(dynamic id) => '/api/support-tickets/$id/';
  static const String ratings = '/api/ratings/';

  // Commission, Cancellation & Offers
  static const String commissionConfig = '/api/commission-config/';
  static String activeCommissionConfig(String serviceType) =>
      '/api/commission-config/active_config/?service_type=$serviceType';
  static const String cancellationRules = '/api/cancellation-rules/';
  static String calculateCancellationCharge({
    required String serviceType,
    required String cancellerType,
    required dynamic fareAmount,
  }) =>
      '/api/cancellation-rules/calculate_charge/?service_type=$serviceType&canceller_type=$cancellerType&fare_amount=$fareAmount';
  static const String offers = '/api/offers/';
  static const String activeOffers = '/api/offers/active_offers/';
  static const String validatePromo = '/api/offers/validate_promo/';

  // ===========================================================================
  // RIDER ENDPOINTS

  static String riderProfile({dynamic driverId}) =>
      _driverQueryEndpoint('/api/rider/profile/', driverId: driverId);
  static String riderDocuments({dynamic driverId}) =>
      _driverQueryEndpoint('/api/rider/documents/', driverId: driverId);
  static String riderBankAccount({dynamic driverId}) =>
      _driverQueryEndpoint('/api/rider/bank-account/', driverId: driverId);
  static const String updateRiderBankAccount = '/api/rider/bank-account/';
  static String riderRatings({dynamic driverId}) =>
      _driverQueryEndpoint('/api/rider/ratings/', driverId: driverId);
  static String riderSupport({dynamic driverId}) =>
      _driverQueryEndpoint('/api/rider/support/', driverId: driverId);
  static const String riderPrivacyPolicy = '/api/rider/privacy-policy/';
  static const String riderLogout = '/api/rider/logout/';

  // Vehicles
  static const String rideVehicleTypes = '/api/ride/vehicle-types/';
  static String riderVehicles({dynamic driverId}) =>
      _driverQueryEndpoint('/api/rider/vehicles/', driverId: driverId);
  static String riderVehicleById(dynamic id) => '/api/rider/vehicles/$id/';

  // Bookings
  static const String riderBookings = '/api/rider-bookings/';

  // Earnings
  static String riderEarnings({dynamic driverId}) =>
      _driverQueryEndpoint('/api/rider/earnings/', driverId: driverId);

  // ===========================================================================
  // 2. PORTER ENDPOINTS

  static String driverProfile({dynamic driverId}) =>
      _driverQueryEndpoint('/api/driver/profile/', driverId: driverId);
  static String driverDocuments({dynamic driverId}) =>
      _driverQueryEndpoint('/api/driver/documents/', driverId: driverId);
  static String driverBankAccount({dynamic driverId}) =>
      _driverQueryEndpoint('/api/driver/bank-account/', driverId: driverId);
  static String driverRatings({dynamic driverId}) =>
      _driverQueryEndpoint('/api/driver/ratings/', driverId: driverId);
  static String driverSafetySos({dynamic driverId}) =>
      _driverQueryEndpoint('/api/driver/safety-sos/', driverId: driverId);
  static String driverSupport({dynamic driverId}) =>
      _driverQueryEndpoint('/api/driver/support/', driverId: driverId);
  static const String createDriverSupportTicket = '/api/driver/support/';
  static const String driverPrivacyPolicy = '/api/driver/privacy-policy/';
  static const String driverLogout = '/api/driver/logout/';
  static const String porterVehicleTypes = '/api/porter/vehicle-types/';

  // Vehicles
  static const String transportVehicleTypes = '/api/transport/vehicle-types/';
  static String porterVehicles({dynamic driverId}) =>
      _driverQueryEndpoint('/api/porter/vehicles/', driverId: driverId);
  static String porterVehicleById(dynamic id) => '/api/porter/vehicles/$id/';

  // Parcel Bookings & Workflow
  static const String parcelBookings = '/api/parcel-bookings/';
  static String acceptParcelBooking(dynamic id) =>
      '/api/parcel-bookings/$id/accept/';
  static String parcelBookingWorkflow(dynamic id) =>
      '/api/parcel-bookings/$id/workflow/';
  static String updateParcelBookingStatus(dynamic id) =>
      '/api/parcel-bookings/$id/update_status/';
  static String parcelGoodsLoaded(dynamic id) =>
      '/api/parcel-bookings/$id/goods-loaded/';
  static String parcelInTransit(dynamic id) =>
      '/api/parcel-bookings/$id/in-transit/';
  static String verifyParcelReceiverPin(dynamic id) =>
      '/api/parcel-bookings/$id/verify-receiver-pin/';

  // Earnings
  static const String porterEarnings = '/api/porter/earnings/';

  // ===========================================================================
  // 3. TRUCK ENDPOINTS (TRUCK / BLACKBUCK / FLEET)

  // BlackBuck (Truck Driver)
  static String blackbuckProfile({dynamic blackbuckId}) =>
      _queryEndpoint('/api/blackbuck/profile/', 'blackbuck_id',
          id: blackbuckId);
  static String blackbuckDocuments({dynamic blackbuckId}) =>
      _queryEndpoint('/api/blackbuck/documents/', 'blackbuck_id',
          id: blackbuckId);
  static String blackbuckBankAccount({dynamic blackbuckId}) => _queryEndpoint(
        '/api/blackbuck/bank-account/',
        'blackbuck_id',
        id: blackbuckId,
      );
  static String blackbuckRatings({dynamic blackbuckId}) =>
      _queryEndpoint('/api/blackbuck/ratings/', 'blackbuck_id',
          id: blackbuckId);

  // Truck Bookings
  static const String truckBookings = '/api/truck-bookings/';

  // Loads & Quotations
  static const String loads = '/api/loads/';
  static const String availableLoads = '/api/loads/available/';
  static String searchLoads({
    required String pickup,
    required String delivery,
    required String vehicleType,
  }) =>
      '/api/loads/search/?pickup_location=${Uri.encodeComponent(pickup)}&delivery_location=${Uri.encodeComponent(delivery)}&vehicle_type=${Uri.encodeComponent(vehicleType)}';
  static const String quotations = '/api/quotations/';
  static String acceptQuotation(dynamic id) => '/api/quotations/$id/accept/';
  static String submitLoadBid(dynamic id) => '/api/loads/$id/bid/';
  static const String myLoadBids = '/api/loads/my-bids/';

  // Earnings
  static const String blackbuckEarnings = '/api/blackbuck/earnings/';

  // Fleet Owner Management
  static const String fleetProfile = '/driver/profile/';
  static String fleetDocuments({dynamic driverId}) {
    final id = driverId?.toString().trim() ?? '';
    return id.isNotEmpty
        ? '/api/fleet/documents/?driver_id=${Uri.encodeComponent(id)}'
        : '/api/fleet/documents/';
  }
  static const String fleetBankAccount = '/driver/bank-account/';
  static const String fleetLogout = '/logout/';
  static const String addFleetVehicle = '/vehicles/add/';
  static String updateFleetVehicle(dynamic id) => '/vehicles/$id/';
  static const String fleetManagement = '/api/fleet-management/';
  static const String myFleet = '/api/fleet-management/my_fleet/';
  static String assignDriverToVehicle(dynamic id) =>
      '/api/fleet-management/$id/assign_driver/';
  static String acceptFleetLoad(dynamic id) => '/api/fleet/loads/$id/accept/';
  static String acceptFleetBid(dynamic bidId) =>
      '/api/fleet/bids/$bidId/accept/';
  static String fleetCargoWorkflow(dynamic id) =>
      '/api/fleet/cargo/$id/workflow/';
  static String fleetCargoGoingToPickup(dynamic id) =>
      '/api/fleet/cargo/$id/going-to-pickup/';
  static String fleetCargoArrivedAtPickup(dynamic id) =>
      '/api/fleet/cargo/$id/arrived-at-pickup/';
  static String fleetCargoGoodsLoaded(dynamic id) =>
      '/api/fleet/cargo/$id/goods-loaded/';
  static String fleetCargoInTransit(dynamic id) =>
      '/api/fleet/cargo/$id/in-transit/';
  static String fleetCargoVerifyReceiverPin(dynamic id) =>
      '/api/fleet/cargo/$id/verify-receiver-pin/';
  static String fleetCargoCompleteDelivery(dynamic id) =>
      '/api/fleet/cargo/$id/complete-delivery/';
  static String fleetCargoCustomerLocation(dynamic id) =>
      '/api/fleet/cargo/$id/customer-location/';
  static const String fleetAssignedLoads = '/api/fleet/loads/assigned/';
  static String fleetBidDetails(dynamic bidId) => '/api/fleet/bids/$bidId/';
  static const String fleetEarnings = '/api/fleet/earnings/';

  // ===========================================================================
  // 4. ECOM ENDPOINTS
}
