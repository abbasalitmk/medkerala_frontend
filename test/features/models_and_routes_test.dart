import 'package:flutter_test/flutter_test.dart';
import 'package:medkerala/core/location/location_state.dart';
import 'package:medkerala/core/network/endpoints.dart';
import 'package:medkerala/core/push/deep_link_handler.dart';
import 'package:medkerala/core/router/routes.dart';
import 'package:medkerala/core/storage/storage_keys.dart';
import 'package:medkerala/features/ambulance/data/ambulance_repository.dart';
import 'package:medkerala/features/auth/data/user_model.dart';
import 'package:medkerala/features/blood/data/blood_repository.dart';
import 'package:medkerala/features/emergency/data/emergency_repository.dart';
import 'package:medkerala/features/hospitals/data/hospital_repository.dart';
import 'package:medkerala/features/notifications/data/notification_repository.dart';

void main() {
  group('DeepLinkHandler', () {
    test('routes blood, trip, driver, and sos notifications', () {
      expect(
        DeepLinkHandler.routeFromPushData(
          const {'type': 'blood_request_match', 'id': 'br-1'},
        ),
        AppRoutes.bloodRequestDetailPath('br-1'),
      );
      expect(
        DeepLinkHandler.routeFromPushData(
          const {'type': 'blood_request_response', 'blood_request_id': 'br-2'},
        ),
        AppRoutes.bloodRequestDetailPath('br-2'),
      );
      expect(
        DeepLinkHandler.routeFromPushData(
          const {'type': 'trip_offer'},
        ),
        AppRoutes.driverHome,
      );
      expect(
        DeepLinkHandler.routeFromPushData(
          const {'type': 'trip_status', 'trip_id': 't-9'},
        ),
        AppRoutes.ambulanceTripPath('t-9'),
      );
      expect(
        DeepLinkHandler.routeFromPushData(
          const {'type': 'emergency_hospital_response', 'emergency_id': 'e-4'},
        ),
        AppRoutes.sosActivePath('e-4'),
      );
    });
  });

  group('Endpoints & Models', () {
    test('matches backend API specification paths', () {
      expect(Endpoints.authLogin, 'auth/login/');
      expect(Endpoints.authGuest, 'auth/guest/');
      expect(Endpoints.appConfig, 'app-config/');
      expect(Endpoints.ambulanceTrips, 'ambulance-trips/');
      expect(Endpoints.bloodRequestFulfil('abc'), 'blood-requests/abc/fulfil/');
      expect(Endpoints.driverMe, 'driver/me/');
      expect(Endpoints.driverOfferReject('o1'), 'driver/offers/o1/reject/');
      expect(Endpoints.driverTripCancel('t1'), 'driver/trips/t1/cancel/');
      expect(
        Endpoints.emergencySuitableHospitals('SNAKE_BITE'),
        'emergency-types/SNAKE_BITE/hospitals/',
      );
    });

    test('parses live backend User, EmergencyContact & Notification schemas', () {
      final user = UserModel.fromJson(const {
        'id': 'u1',
        'full_name': 'Anoop',
        'role': 'ambulance_driver',
        'phone': '+919847000001',
        'district': {'id': 'd-1', 'code': 'KKD', 'name': 'Kozhikode'},
        'notification_preferences': {
          'blood_requests': true,
          'broadcasts': false,
          'trip_updates': true,
        },
      });
      expect(user.isDriver, isTrue);
      expect(user.needsProfileSetup, isFalse);
      expect(user.districtId, 'd-1');
      expect(user.districtCode, 'KKD');
      expect(user.notificationPreferences['broadcasts'], isFalse);

      final contact = EmergencyContactModel.fromJson(const {
        'id': 'ec-1',
        'name': 'Amma',
        'phone': '+919876543210',
        'relation': 'parent',
        'is_primary': true,
        'is_app_user': false,
      });
      expect(contact.relation, 'parent');
      expect(contact.isPrimary, isTrue);

      final notif = AppNotificationModel.fromJson(const {
        'id': 'n-1',
        'type': 'blood_request_match',
        'title': 'Urgent O+ needed',
        'body': '2 units needed at Medical College',
        'priority': 'critical',
        'is_read': false,
        'data': {'blood_request_id': 'br-7'},
      });
      expect(notif.notificationType, 'blood_request_match');
      expect(notif.priority, 'critical');
    });

    test('parses live backend Hospital, BedAvailability & SuitableHospital schemas', () {
      final hosp = HospitalModel.fromJson(const {
        'id': 'h1',
        'name': 'General Hospital Kozhikode',
        'name_ml': 'ജനറൽ ആശുപത്രി കോഴിക്കോട്',
        'hospital_type': 'general',
        'ownership': 'government',
        'address_line': 'Beach Rd',
        'locality': 'Kozhikode',
        'phone': '+914952365917',
        'emergency_phone': '+914952365917',
        'is_24x7': true,
        'has_emergency_dept': true,
        'key_facilities': ['ASV', 'ARV', 'BLOOD_BANK'],
        'matched_facilities': ['ASV', 'ICU'],
        'missing_facilities': ['TRAUMA_CARE'],
        'icu_beds_available': 6,
        'data_updated_at': '2026-12-06T14:02:39.933885+05:30',
        'beds': [
          {'bed_type': 'icu', 'total': 20, 'available': 6},
        ],
        'specialties': [
          {'id': 's1', 'slug': 'general-medicine', 'name': 'General Medicine'},
        ],
      });
      expect(hosp.localizedName('ml'), 'ജനറൽ ആശുപത്രി കോഴിക്കോട്');
      expect(hosp.icuAvailable, 6);
      expect(hosp.hasBloodBank, isTrue);
      expect(hosp.beds.first.totalBeds, 20);
      expect(hosp.beds.first.availableBeds, 6);
      expect(hosp.bedsUpdatedAt, isNotNull);
      expect(hosp.matchedFacilities, ['ASV', 'ICU']);
      expect(hosp.missingFacilities, ['TRAUMA_CARE']);
      expect(hosp.specialtyNames, ['General Medicine']);
    });

    test('parses live backend EmergencyType nested first_aid & EmergencyDetail', () {
      final et = EmergencyTypeModel.fromJson(const {
        'id': 'et1',
        'code': 'SNAKE_BITE',
        'name': 'Snake bite',
        'name_ml': 'പാമ്പുകടി',
        'description': 'ASV needed',
        'icon': 'snake',
        'color': '#2E7D32',
        'priority': 1,
        'required_facilities': ['ASV', 'ICU'],
        'recommended_vehicle_type': 'als',
        'first_aid': {
          'do': ['Keep the person calm'],
          'dont': ['Do not cut the wound'],
        },
        'first_aid_en': {
          'do': ['Keep the person calm'],
          'dont': ['Do not cut the wound'],
        },
        'first_aid_ml': {
          'do': ['രോഗിയെ ശാന്തമാക്കി കിടത്തുക'],
          'dont': ['മുറിവ് കീറരുത്'],
        },
      });
      expect(et.localizedName('ml'), 'പാമ്പുകടി');
      expect(et.localizedDos('en'), ['Keep the person calm']);
      expect(et.localizedDos('ml'), ['രോഗിയെ ശാന്തമാക്കി കിടത്തുക']);
      expect(et.localizedDonts('en'), ['Do not cut the wound']);
      expect(et.requiredFacilities, ['ASV', 'ICU']);

      final sos = EmergencyRequestModel.fromJson(const {
        'id': 'sos-1',
        'status': 'active',
        'emergency_type': {'code': 'SNAKE_BITE', 'name': 'Snake bite'},
        'address': 'Beach Rd, Kozhikode',
        'description': 'Bitten on ankle',
        'trip': {'id': 'trip-9', 'status': 'searching'},
        'alerts': [
          {
            'id': 'al-1',
            'status': 'seen',
            'distance_km': '1.2',
            'hospital': {
              'id': 'h1',
              'name': 'General Hospital',
              'emergency_phone': '+914952365917',
            },
          },
        ],
      });
      expect(sos.ambulanceTripId, 'trip-9');
      expect(sos.hospitalAlerts.length, 1);
      expect(sos.hospitalAlerts.first.hospitalName, 'General Hospital');
      expect(sos.hospitalAlerts.first.hospitalPhone, '+914952365917');
    });

    test('parses live backend BloodRequest, DonorProfile & AmbulanceTrip schemas', () {
      final donor = DonorProfileModel.fromJson(const {
        'id': 'd1',
        'blood_group': 'O+',
        'weight_kg': '68.5',
        'is_eligible': true,
        'is_available': true,
        'distance_band': '< 5 km',
      });
      expect(donor.weightKg, 68.5);
      expect(donor.distanceBand, '< 5 km');

      final req = BloodRequestModel.fromJson(const {
        'id': 'r1',
        'blood_group': 'O+',
        'component': 'prbc',
        'units_needed': 2,
        'units_fulfilled': 1,
        'urgency': 'critical',
        'status': 'open',
        'patient_name': 'Ravi',
        'hospital_name': 'General Hospital',
        'is_mine': true,
        'notified_count': 12,
        'accepted_count': 2,
      });
      expect(req.bloodGroup, 'O+');
      expect(req.isMine, isTrue);
      expect(req.notifiedCount, 12);

      final trip = AmbulanceTripModel.fromJson(const {
        'id': 't1',
        'status': 'en_route_destination',
        'vehicle_type': 'als',
        'pickup_address': 'Kaloor, Kochi',
        'eta_seconds': 420,
        'ambulance': {
          'registration_number': 'KL-07-AB-1234',
          'provider_name': 'Kaniv 108',
          'driver': {'name': 'Suresh', 'phone': '+919847000001'},
        },
      });
      expect(trip.isTerminal, isFalse);
      expect(trip.etaMinutes, 7);
      expect(trip.driverName, 'Suresh');
      expect(trip.driverPhone, '+919847000001');

      const loc = UserLocation(
        lat: 9.9816,
        lng: 76.2673,
        source: LocationSource.gps,
        address: 'Kochi, Kerala',
        districtCode: 'EKM',
      );
      expect(UserLocation.fromJson(loc.toJson()), loc);
      expect(CacheKey.lastLocation.key, 'last_location');
    });
  });
}
