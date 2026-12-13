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
    this.shortAddress = '',
    this.road = '',
    this.sublocality = '',
    this.locality = '',
    this.pincode = '',
    this.districtCode,
    this.districtName,
    this.updatedAt,
  });

  /// Thiruvananthapuram fallback centroid when GPS and user district are unavailable.
  static const UserLocation keralaDefault = UserLocation(
    lat: 8.5241,
    lng: 76.9366,
    source: LocationSource.district,
    address: 'Thiruvananthapuram, Kerala',
    shortAddress: 'Thiruvananthapuram',
    locality: 'Thiruvananthapuram',
    districtCode: 'TVM',
    districtName: 'Thiruvananthapuram',
  );

  final double lat;
  final double lng;
  final LocationSource source;
  final String address;
  final String shortAddress;
  final String road;
  final String sublocality;
  final String locality;
  final String pincode;
  final String? districtCode;
  final String? districtName;
  final DateTime? updatedAt;

  String get detailedAddress {
    if (address.trim().isNotEmpty) return address.trim();
    final parts = <String>[
      if (road.trim().isNotEmpty) road.trim(),
      if (sublocality.trim().isNotEmpty) sublocality.trim(),
      if (locality.trim().isNotEmpty) locality.trim(),
      if (districtName != null && districtName!.trim().isNotEmpty)
        districtName!.trim(),
      if (pincode.trim().isNotEmpty) pincode.trim(),
    ];
    if (parts.isNotEmpty) return parts.join(', ');
    return '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';
  }

  String get compactAddress {
    if (shortAddress.trim().isNotEmpty) return shortAddress.trim();
    if (sublocality.trim().isNotEmpty && locality.trim().isNotEmpty) {
      return '${sublocality.trim()}, ${locality.trim()}';
    }
    if (locality.trim().isNotEmpty) return locality.trim();
    if (districtName != null && districtName!.trim().isNotEmpty) {
      return '${districtName!.trim()}, Kerala';
    }
    return detailedAddress;
  }

  factory UserLocation.fromJson(Map<String, dynamic> json) {
    return UserLocation(
      lat: (json['lat'] as num?)?.toDouble() ?? keralaDefault.lat,
      lng: (json['lng'] as num?)?.toDouble() ?? keralaDefault.lng,
      source: LocationSource.fromJson(json['source'] as String?),
      address: (json['address'] as String?) ?? '',
      shortAddress: (json['short_address'] as String?) ?? '',
      road: (json['road'] as String?) ?? '',
      sublocality: (json['sublocality'] as String?) ?? '',
      locality: (json['locality'] as String?) ?? '',
      pincode: (json['pincode'] as String?) ?? '',
      districtCode: json['district_code'] as String?,
      districtName: json['district_name'] as String?,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'lat': lat,
      'lng': lng,
      'source': source.name,
      'address': address,
      'short_address': shortAddress,
      'road': road,
      'sublocality': sublocality,
      'locality': locality,
      'pincode': pincode,
      'district_code': districtCode,
      'district_name': districtName,
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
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
    String? shortAddress,
    String? road,
    String? sublocality,
    String? locality,
    String? pincode,
    String? districtCode,
    String? districtName,
    DateTime? updatedAt,
  }) {
    return UserLocation(
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      source: source ?? this.source,
      address: address ?? this.address,
      shortAddress: shortAddress ?? this.shortAddress,
      road: road ?? this.road,
      sublocality: sublocality ?? this.sublocality,
      locality: locality ?? this.locality,
      pincode: pincode ?? this.pincode,
      districtCode: districtCode ?? this.districtCode,
      districtName: districtName ?? this.districtName,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        lat,
        lng,
        source,
        address,
        shortAddress,
        road,
        sublocality,
        locality,
        pincode,
        districtCode,
        districtName,
        updatedAt,
      ];
}
