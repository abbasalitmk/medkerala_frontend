class Endpoints {
  Endpoints._();

  // Auth
  static const String authFirebase = 'auth/firebase/';
  static const String authDevOtpRequest = 'auth/dev-otp/request/';
  static const String authDevOtpVerify = 'auth/dev-otp/verify/';
  static const String authTokenRefresh = 'auth/token/refresh/';
  static const String authLogout = 'auth/logout/';

  // Me / profile
  static const String me = 'me/';
  static const String meAvatar = 'me/avatar/';
  static const String meLocation = 'me/location/';
  static const String meNotificationPreferences =
      'me/notification-preferences/';
  static const String meEmergencyContacts = 'me/emergency-contacts/';
  static String meEmergencyContact(String id) => 'me/emergency-contacts/$id/';
  static const String meDevices = 'me/devices/';
  static String meDevice(String token) => 'me/devices/$token/';

  // Master data & config
  static const String districts = 'districts/';
  static const String specialties = 'specialties/';
  static const String facilities = 'facilities/';
  static const String helplines = 'helplines/';
  static const String appConfig = 'app-config/';
  static const String reverseGeocode = 'geocode/reverse/';
  static const String health = 'health/';

  // Hospitals
  static const String hospitals = 'hospitals/';
  static String hospitalDetail(String id) => 'hospitals/$id/';
  static const String bloodBanks = 'blood-banks/';

  // Donors & blood requests
  static const String donorMe = 'donors/me/';
  static const String donorMeEligibility = 'donors/me/eligibility/';
  static const String donorMeDonations = 'donors/me/donations/';
  static const String donorsSearch = 'donors/search/';
  static const String bloodRequests = 'blood-requests/';
  static const String myBloodRequests = 'blood-requests/mine/';
  static const String nearbyBloodRequests = 'blood-requests/nearby/';
  static String bloodRequestDetail(String id) => 'blood-requests/$id/';
  static String bloodRequestRespond(String id) =>
      'blood-requests/$id/respond/';
  static String bloodRequestFulfill(String id) =>
      'blood-requests/$id/fulfill/';
  static String bloodRequestCancel(String id) => 'blood-requests/$id/cancel/';

  // Ambulances & driver
  static const String ambulancesNearby = 'ambulances/nearby/';
  static const String ambulanceTrips = 'ambulances/trips/';
  static const String activeAmbulanceTrip = 'ambulances/trips/active/';
  static String ambulanceTripDetail(String id) => 'ambulances/trips/$id/';
  static String ambulanceTripCancel(String id) =>
      'ambulances/trips/$id/cancel/';
  static String ambulanceTripRate(String id) => 'ambulances/trips/$id/rate/';

  static const String driverStatus = 'driver/status/';
  static const String driverLocation = 'driver/location/';
  static const String driverActiveOffer = 'driver/offers/active/';
  static String driverOfferAccept(String id) => 'driver/offers/$id/accept/';
  static String driverOfferReject(String id) => 'driver/offers/$id/reject/';
  static String driverTripStatus(String id) => 'driver/trips/$id/status/';
  static const String driverTrips = 'driver/trips/';

  // Emergencies & SOS
  static const String emergencyTypes = 'emergency-types/';
  static String emergencyTypeDetail(String code) => 'emergency-types/$code/';
  static const String emergencies = 'emergencies/';
  static const String activeEmergency = 'emergencies/active/';
  static String emergencyDetail(String id) => 'emergencies/$id/';
  static String emergencyCancel(String id) => 'emergencies/$id/cancel/';
  static String emergencyResolve(String id) => 'emergencies/$id/resolve/';
  static String emergencyPhoto(String id) => 'emergencies/$id/photo/';

  // Notifications
  static const String notifications = 'notifications/';
  static const String notificationsUnreadCount = 'notifications/unread-count/';
  static String notificationRead(String id) => 'notifications/$id/read/';
  static const String notificationsReadAll = 'notifications/read-all/';

  // WebSocket paths (appended to wsV1BaseUrl)
  static String wsTrip(String tripId) => 'trips/$tripId/';
  static const String wsDriver = 'driver/';
  static String wsEmergency(String sosId) => 'emergencies/$sosId/';
  static const String wsNotifications = 'notifications/';
}
