import 'package:equatable/equatable.dart';

enum LocationSource {
  gps,
  manual,
  district;

  static LocationSource fromJson(String? value) {
    switch (value) {
      case 'manual':
        return LocationSource.manual;
      case 'district':
        return LocationSource.district;
      case 'gps':
      default:
        return LocationSource.gps;
    }
  }
}

class UserLocation extends Equatable {
  const UserLocation({
    required this.lat,
    required this.lng,
    required this.source,
    this.address = '',
    this.districtCode,
  });

  /// Thiruvananthapuram fallback centroid when GPS and user district are unavailable.
  static const UserLocation keralaDefault = UserLocation(
    lat: 8.5241,
    lng: 76.9366,
    source: LocationSource.district,
    address: 'Thiruvananthapuram, Kerala',
    districtCode: 'TVM',
  );

  final double lat;
  final double lng;
  final LocationSource source;
  final String address;
  final String? districtCode;

  factory UserLocation.fromJson(Map<String, dynamic> json) {
    return UserLocation(
      lat: (json['lat'] as num?)?.toDouble() ?? keralaDefault.lat,
      lng: (json['lng'] as num?)?.toDouble() ?? keralaDefault.lng,
      source: LocationSource.fromJson(json['source'] as String?),
      address: (json['address'] as String?) ?? '',
      districtCode: json['district_code'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'lat': lat,
      'lng': lng,
      'source': source.name,
      'address': address,
      'district_code': districtCode,
    };
  }

  Map<String, dynamic> toApiLocationBody() {
    return <String, dynamic>{
      'location': <String, double>{
        'lat': lat,
        'lng': lng,
      },
    };
  }

  UserLocation copyWith({
    double? lat,
    double? lng,
    LocationSource? source,
    String? address,
    String? districtCode,
  }) {
    return UserLocation(
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      source: source ?? this.source,
      address: address ?? this.address,
      districtCode: districtCode ?? this.districtCode,
    );
  }

  @override
  List<Object?> get props => [lat, lng, source, address, districtCode];
}
