/// Centralized API Endpoints for COOLI Driver & Partner Backend
class ApiEndpoints {
  // Base URL
  static const String baseUrl = 'https://cooliedriver.pythonanywhere.com';

  // Authentication
  static const String registerDriver = '/api/register/driver/';
  static const String sendOtp = '/api/send-otp/';
  static const String verifyOtp = '/api/verify-otp/';
  static const String checkApprovalStatus = '/api/check-approval-status/';
  static const String refreshToken = '/api/token/refresh/';
  static String approveDriver(dynamic driverId) =>
      '/api/admin/drivers/$driverId/approve/';
  static String rejectDriver(dynamic driverId) =>
      '/api/admin/drivers/$driverId/reject/';

  // Driver Management
  static const String drivers = '/api/drivers/';
  static String _driverQueryEndpoint(String path, {dynamic driverId}) =>
      _queryEndpoint(path, 'driver_id', id: driverId);

  static String _queryEndpoint(String path, String paramName, {dynamic id}) {
    final idStr = id?.toString().trim() ?? '';
    if (idStr.isEmpty) return path;
    return '$path?$paramName=${Uri.encodeQueryComponent(idStr)}';
  }

  static String driverProfile({dynamic driverId}) =>
      _driverQueryEndpoint('/api/driver/profile/', driverId: driverId);
  static const String fleetProfile = '/driver/profile/';
  static String riderProfile({dynamic driverId}) =>
      _driverQueryEndpoint('/api/rider/profile/', driverId: driverId);
  static String blackbuckProfile({dynamic blackbuckId}) =>
      _queryEndpoint('/api/blackbuck/profile/', 'blackbuck_id', id: blackbuckId);
  static String driverDocuments({dynamic driverId}) =>
      _driverQueryEndpoint('/api/driver/documents/', driverId: driverId);
  static const String fleetDocuments = '/driver/documents/';
  static String riderDocuments({dynamic driverId}) =>
      _driverQueryEndpoint('/api/rider/documents/', driverId: driverId);
  static String blackbuckDocuments({dynamic blackbuckId}) =>
      _queryEndpoint('/api/blackbuck/documents/', 'blackbuck_id', id: blackbuckId);
  static String driverBankAccount({dynamic driverId}) =>
      _driverQueryEndpoint('/api/driver/bank-account/', driverId: driverId);
  static const String fleetBankAccount = '/driver/bank-account/';
  static String riderBankAccount({dynamic driverId}) =>
      _driverQueryEndpoint('/api/rider/bank-account/', driverId: driverId);
  static String blackbuckBankAccount({dynamic blackbuckId}) => _queryEndpoint(
        '/api/blackbuck/bank-account/',
        'blackbuck_id',
        id: blackbuckId,
      );
  static const String updateRiderBankAccount = '/api/rider/bank-account/';
  static String driverRatings({dynamic driverId}) =>
      _driverQueryEndpoint('/api/driver/ratings/', driverId: driverId);
  static String riderRatings({dynamic driverId}) =>
      _driverQueryEndpoint('/api/rider/ratings/', driverId: driverId);
  static String blackbuckRatings({dynamic blackbuckId}) =>
      _queryEndpoint('/api/blackbuck/ratings/', 'blackbuck_id', id: blackbuckId);
  static String driverSafetySos({dynamic driverId}) =>
      _driverQueryEndpoint('/api/driver/safety-sos/', driverId: driverId);
  static String driverSupport({dynamic driverId}) =>
      _driverQueryEndpoint('/api/driver/support/', driverId: driverId);
  static String riderSupport({dynamic driverId}) =>
      _driverQueryEndpoint('/api/rider/support/', driverId: driverId);
  static const String createDriverSupportTicket = '/api/driver/support/';
  static const String driverPrivacyPolicy = '/api/driver/privacy-policy/';
  static const String riderPrivacyPolicy = '/api/rider/privacy-policy/';
  static const String driverLogout = '/api/driver/logout/';
  static const String riderLogout = '/api/rider/logout/';
  static const String fleetLogout = '/logout/';
  static String driverById(dynamic id) => '/api/drivers/$id/';
  static const String updateLocation = '/api/drivers/update_location/';
  static const String toggleOnline = '/api/drivers/toggle_online/';
  static const String driverDashboard = '/api/drivers/dashboard/';
  static String matchDrivers(dynamic bookingId) =>
      '/api/drivers/match_drivers/?booking_id=$bookingId';

  // Vehicle Management
  static const String vehicles = '/api/vehicles/';
  static const String addFleetVehicle = '/vehicles/add/';
  static const String rideVehicleTypes = '/api/ride/vehicle-types/';
  static const String transportVehicleTypes = '/api/transport/vehicle-types/';
  static String vehicleById(dynamic id) => '/api/vehicles/$id/';
  static String porterVehicleById(dynamic id) => '/api/porter/vehicles/$id/';
  static String porterVehicles({dynamic driverId}) =>
      _driverQueryEndpoint('/api/porter/vehicles/', driverId: driverId);
  static String riderVehicleById(dynamic id) => '/api/rider/vehicles/$id/';
  static String riderVehicles({dynamic driverId}) =>
      _driverQueryEndpoint('/api/rider/vehicles/', driverId: driverId);
  static String updateVehicleStatus(dynamic id) =>
      '/api/vehicles/$id/update_status/';

  // Booking Management
  static const String pendingBookings = '/api/bookings/pending_requests/';
  static const String bookings = '/api/bookings/';
  static const String riderBookings = '/api/rider-bookings/';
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

  static String bookingById(dynamic id) => '/api/bookings/$id/';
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

  // Trip Management
  static const String trips = '/api/trips/';
  static String tripById(dynamic id) => '/api/trips/$id/';
  static String updateTripStatus(dynamic id) => '/api/trips/$id/update_status/';
  static String uploadPod(dynamic id) => '/api/trips/$id/upload_pod/';

  // Earnings & Wallet
  static const String earnings = '/api/earnings/';
  static const String earningsSummary = '/api/earnings/summary/';
  static const String porterEarnings = '/api/porter/earnings/';
  static const String blackbuckEarnings = '/api/blackbuck/earnings/';
  static const String myWallet = '/api/wallets/my_wallet/';
  static const String withdrawWallet = '/api/wallets/withdraw/';
  static const String walletTransactions = '/api/wallet-transactions/';

  // Notifications
  static const String notifications = '/api/notifications/';
  static String markNotificationRead(dynamic id) =>
      '/api/notifications/$id/mark_read/';
  static const String markAllNotificationsRead =
      '/api/notifications/mark_all_read/';

  // Load & Quotations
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

  // Support Tickets
  static const String supportTickets = '/api/support-tickets/';
  static String supportTicketById(dynamic id) => '/api/support-tickets/$id/';

  // Ratings
  static const String ratings = '/api/ratings/';

  // Fleet Management
  static const String fleetManagement = '/api/fleet-management/';
  static const String myFleet = '/api/fleet-management/my_fleet/';
  static String assignDriverToVehicle(dynamic id) =>
      '/api/fleet-management/$id/assign_driver/';

  // Commission & Cancellation & Offers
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

  //Truck / BlackBluck

  static const String truckBookings = '/api/truck-bookings/';
}
