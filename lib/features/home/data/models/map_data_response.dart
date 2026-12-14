class MapDataResponse {
  bool? success;
  double? zoomLevel;
  UserLocation? userLocation;
  MapBounds? mapBounds;
  int? count;
  List<AddressData>? data;
  bool? hasMore;

  MapDataResponse({
    this.success,
    this.zoomLevel,
    this.userLocation,
    this.mapBounds,
    this.count,
    this.data,
    this.hasMore,
  });

  MapDataResponse.fromJson(Map<String, dynamic> json) {
    success = json['success'] is bool ? json['success'] as bool : null;
    hasMore = json['has_more'] is bool ? json['has_more'] as bool : null;
    zoomLevel = _number(json['zoom_level']);
    userLocation = json['user_location'] != null
        ? UserLocation.fromJson(json['user_location'])
        : null;
    mapBounds = json['map_bounds'] != null
        ? MapBounds.fromJson(json['map_bounds'])
        : null;
    count = _integer(json['count']);
    final rows = json['data'];
    if (rows is List) {
      data = rows
          .whereType<Map>()
          .map((row) => AddressData.fromJson(Map<String, dynamic>.from(row)))
          .toList();
    }
  }
}

class UserLocation {
  dynamic latitude;
  dynamic longitude;

  UserLocation({this.latitude, this.longitude});

  UserLocation.fromJson(Map<String, dynamic> json) {
    latitude = json['latitude'];
    longitude = json['longitude'];
  }
}

class MapBounds {
  double? north;
  double? south;
  double? east;
  double? west;

  MapBounds({this.north, this.south, this.east, this.west});

  MapBounds.fromJson(Map<String, dynamic> json) {
    north = _number(json['north']);
    south = _number(json['south']);
    east = _number(json['east']);
    west = _number(json['west']);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['north'] = north;
    data['south'] = south;
    data['east'] = east;
    data['west'] = west;
    return data;
  }
}

class AddressData {
  int? id;
  String? longitude;
  String? latitude;
  String? cordinate;
  String? zipCode;
  String? area;
  String? zone;
  String? subZone;
  String? street;
  String? houseNum;
  String? fullAddressDetail;
  String? locationName;
  dynamic distance;

  AddressData({
    this.id,
    this.longitude,
    this.latitude,
    this.cordinate,
    this.zipCode,
    this.area,
    this.zone,
    this.subZone,
    this.street,
    this.houseNum,
    this.fullAddressDetail,
    this.locationName,
    this.distance,
  });

  AddressData.fromJson(Map<String, dynamic> json) {
    id = _integer(json['id']);
    longitude = json['longitude']?.toString();
    latitude = json['latitude']?.toString();
    cordinate = json['cordinate']?.toString();
    zipCode = json['zip_code']?.toString();
    area = json['area']?.toString();
    zone = json['zone']?.toString();
    subZone = json['sub_zone']?.toString();
    street = json['street']?.toString();
    houseNum = json['house_num']?.toString();
    fullAddressDetail = json['full_address_detail']?.toString();
    locationName = json['location_name']?.toString();
    distance = json['distance'];
  }

  bool get hasValidMapIdentity {
    final lat = _number(latitude);
    final lng = _number(longitude);
    return id != null &&
        lat != null &&
        lng != null &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180 &&
        !(lat == 0 && lng == 0) &&
        (houseNum?.trim().isNotEmpty ?? false);
  }

  String get mapLabel => [
    houseNum?.trim(),
    subZone?.trim(),
  ].whereType<String>().where((part) => part.isNotEmpty).join(' ');

  Map<String, dynamic> toJson() => {
    'id': id,
    'latitude': latitude,
    'longitude': longitude,
    'house_num': houseNum,
    'sub_zone': subZone,
    'zone': zone,
    'street': street,
    'full_address_detail': fullAddressDetail,
    'location_name': locationName,
  };
}

double? _number(Object? value) {
  final parsed = double.tryParse(value?.toString() ?? '');
  return parsed != null && parsed.isFinite ? parsed : null;
}

int? _integer(Object? value) {
  if (value is int) return value;
  if (value is String) {
    final exact = int.tryParse(value);
    if (exact != null) return exact;
  }
  final parsed = _number(value);
  return parsed != null && parsed == parsed.truncateToDouble()
      ? parsed.toInt()
      : null;
}
