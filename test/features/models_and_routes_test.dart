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
          const {'type': 'sos_update', 'emergency_id': 'e-4'},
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
      expect(
        Endpoints.emergencySuitableHospitals('SNAKE_BITE'),
        'emergency-types/SNAKE_BITE/hospitals/',
      );
    });

    test('parses UserModel, HospitalModel, BloodRequestModel, AmbulanceTripModel, EmergencyTypeModel', () {
      final user = UserModel.fromJson(const {
        'id': 'u1',
        'full_name': 'Anoop',
        'role': 'ambulance_driver',
        'phone': '+919847000001',
      });
      expect(user.isDriver, isTrue);
      expect(user.needsProfileSetup, isFalse);

      final guest = UserModel.fromJson(const {
        'id': 'g1',
        'full_name': 'Guest',
        'role': 'citizen',
        'is_guest': true,
        'device_id': 'and-test-01',
        'last_known_location': {'lat': 9.9816, 'lng': 76.2673},
      });
      expect(guest.isGuest, isTrue);
      expect(guest.isSignedInAccount, isFalse);
      expect(guest.needsProfileSetup, isFalse);
      expect(guest.lastKnownLat, 9.9816);
      expect(guest.lastKnownLng, 76.2673);
      expect(CacheKey.lastLocation.key, 'last_location');

      const loc = UserLocation(
        lat: 9.9816,
        lng: 76.2673,
        source: LocationSource.gps,
        address: 'Kochi, Kerala',
        districtCode: 'EKM',
      );
      expect(UserLocation.fromJson(loc.toJson()), loc);

      final hosp = HospitalModel.fromJson(const {
        'id': 'h1',
        'name_en': 'Ernakulam General Hospital',
        'name_ml': 'എറണാകുളം ജനറൽ ആശുപത്രി',
        'address': 'Hospital Rd, Kochi',
        'phone_primary': '+914842361251',
        'icu_beds_available': 6,
      });
      expect(hosp.localizedName('ml'), 'എറണാകുളം ജനറൽ ആശുപത്രി');
      expect(hosp.icuAvailable, 6);

      final req = BloodRequestModel.fromJson(const {
        'id': 'r1',
        'blood_group': 'O+',
        'units_needed': 2,
        'units_fulfilled': 1,
        'urgency': 'critical',
        'status': 'open',
        'patient_name': 'Ravi',
        'hospital_name': 'General Hospital',
      });
      expect(req.bloodGroup, 'O+');

      final trip = AmbulanceTripModel.fromJson(const {
        'id': 't1',
        'status': 'en_route_pickup',
        'vehicle_type': 'als',
        'pickup_address': 'Kaloor, Kochi',
      });
      expect(trip.isTerminal, isFalse);

      final et = EmergencyTypeModel.fromJson(const {
        'id': 'et1',
        'code': 'SNAKE_BITE',
        'name_en': 'Snake bite',
        'name_ml': 'പാമ്പുകടി',
        'description_en': 'ASV needed',
        'description_ml': 'ASV ആവശ്യമാണ്',
        'first_aid_do_en': ['Keep calm'],
        'first_aid_do_ml': ['ശാന്തമായിരിക്കുക'],
        'first_aid_dont_en': ['Do not cut'],
        'first_aid_dont_ml': ['മുറിക്കരുത്'],
      });
      expect(et.localizedName('ml'), 'പാമ്പുകടി');
      expect(et.localizedDos('en'), ['Keep calm']);
    });
  });
}
