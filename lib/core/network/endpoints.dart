class Endpoints {
  Endpoints._();

  // Auth (SimpleJWT + Firebase + Dev OTP)
  static const String authFirebase = 'auth/firebase/';
  static const String authLogin = 'auth/login/';
  static const String authRegister = 'auth/register/';
  static const String authGuest = 'auth/guest/';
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
  static const String hospitalRegister = 'hospitals/register/';
  static String hospitalDetail(String id) => 'hospitals/$id/';
  static const String bloodBanks = 'blood-banks/';

  // Donors & blood requests
  static const String donorMe = 'donors/me/';
  static const String donorMeAvailability = 'donors/me/availability/';
  static const String donorMeEligibility = 'donors/me/eligibility/';
  static const String donorMeDonations = 'donors/me/donations/';
  static const String donorsSearch = 'donors/search/';
  static const String bloodRequests = 'blood-requests/';
  static const String nearbyBloodRequests = 'blood-requests/nearby/';
  static String bloodRequestDetail(String id) => 'blood-requests/$id/';
  static String bloodRequestResponses(String id) =>
      'blood-requests/$id/responses/';
  static String bloodRequestRespond(String id) =>
      'blood-requests/$id/respond/';
  static String bloodRequestFulfil(String id) => 'blood-requests/$id/fulfil/';
  static String bloodRequestCancel(String id) => 'blood-requests/$id/cancel/';

  // Ambulances & driver
  static const String ambulancesNearby = 'ambulances/nearby/';
  static const String ambulanceTrips = 'ambulance-trips/';
  static const String activeAmbulanceTrip = 'ambulance-trips/active/';
  static String ambulanceTripDetail(String id) => 'ambulance-trips/$id/';
  static String ambulanceTripCancel(String id) => 'ambulance-trips/$id/cancel/';
  static String ambulanceTripRate(String id) => 'ambulance-trips/$id/rate/';

  static const String driverMe = 'driver/me/';
  static const String driverStatus = 'driver/status/';
  static const String driverLocation = 'driver/location/';
  static const String driverOffers = 'driver/offers/';
  static String driverOfferAccept(String id) => 'driver/offers/$id/accept/';
  static String driverOfferReject(String id) => 'driver/offers/$id/reject/';
  static String driverOfferDecline(String id) => driverOfferReject(id);
  static String driverTripStatus(String id) => 'driver/trips/$id/status/';
  static String driverTripCancel(String id) => 'driver/trips/$id/cancel/';
  static const String driverTrips = 'driver/trips/';

  // Emergencies & SOS
  static const String emergencyTypes = 'emergency-types/';
  static String emergencyTypeDetail(String code) => 'emergency-types/$code/';
  static String emergencySuitableHospitals(String code) =>
      'emergency-types/$code/hospitals/';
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
