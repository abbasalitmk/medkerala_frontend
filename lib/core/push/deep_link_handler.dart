import 'package:medkerala/core/router/routes.dart';

class DeepLinkHandler {
  DeepLinkHandler._();

  static String? routeFromPushData(Map<String, dynamic> data) {
    final type = (data['type'] ?? '').toString().toLowerCase();
    final id = (data['id'] ??
            data['trip_id'] ??
            data['blood_request_id'] ??
            data['emergency_id'] ??
            '')
        .toString();

    switch (type) {
      case 'blood_request_match':
      case 'donor_accepted':
      case 'blood_request':
        return id.isNotEmpty
            ? AppRoutes.bloodRequestDetailPath(id)
            : AppRoutes.blood;
      case 'trip_offer':
        return AppRoutes.driverHome;
      case 'trip_status':
      case 'ambulance_assigned':
      case 'ambulance_trip':
        return id.isNotEmpty
            ? AppRoutes.ambulanceTripPath(id)
            : AppRoutes.ambulance;
      case 'sos_update':
      case 'emergency_alert':
      case 'sos':
        return id.isNotEmpty ? AppRoutes.sosActivePath(id) : AppRoutes.emergency;
      case 'broadcast':
      case 'announcement':
        return AppRoutes.notifications;
      default:
        return AppRoutes.notifications;
    }
  }
}
