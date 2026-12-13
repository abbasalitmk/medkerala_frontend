class AppRoutes {
  AppRoutes._();

  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String upgrade = '/upgrade';
  static const String login = '/login';
  static const String register = '/register';
  static const String otp = '/otp';
  static const String profileSetup = '/profile-setup';

  static const String home = '/home';
  static const String hospitals = '/hospitals';
  static const String hospitalRegister = '/hospitals/register';
  static const String hospitalDetail = '/hospitals/:id';
  static const String blood = '/blood';
  static const String bloodRequestNew = '/blood/request';
  static const String bloodRequestDetail = '/blood/request/:id';
  static const String donorRegister = '/blood/donor-register';
  static const String ambulance = '/ambulance';
  static const String ambulanceTrip = '/ambulance/trip/:id';
  static const String emergency = '/emergency';
  static const String firstAidDetail = '/emergency/:code';
  static const String sosTrigger = '/sos/new';
  static const String sosActive = '/sos/:id';

  static const String driverHome = '/driver';
  static const String driverTrips = '/driver/trips';

  static const String notifications = '/notifications';
  static const String profile = '/profile';
  static const String editProfile = '/profile/edit';
  static const String emergencyContacts = '/profile/contacts';
  static const String settings = '/settings';
  static const String about = '/about';

  static String hospitalDetailPath(String id) => '/hospitals/$id';
  static String bloodRequestDetailPath(String id) => '/blood/request/$id';
  static String ambulanceTripPath(String id) => '/ambulance/trip/$id';
  static String firstAidDetailPath(String code) => '/emergency/$code';
  static String sosTriggerPath({String? code}) =>
      code != null && code.isNotEmpty ? '/sos/new?type=$code' : '/sos/new';
  static String sosActivePath(String id) => '/sos/$id';
}
