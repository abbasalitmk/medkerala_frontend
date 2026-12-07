enum StorageBox {
  settings('settings'),
  cache('cache');

  const StorageBox(this.boxName);
  final String boxName;
}

enum SecureStorageKey {
  accessToken('access_token'),
  refreshToken('refresh_token');

  const SecureStorageKey(this.key);
  final String key;
}

enum SettingsKey {
  localeCode('locale_code'),
  onboarded('onboarded'),
  lastUserId('last_user_id'),
  deviceId('device_id');

  const SettingsKey(this.key);
  final String key;
}

enum CacheKey {
  appConfig('app_config'),
  districts('districts'),
  specialties('specialties'),
  facilities('facilities'),
  emergencyTypes('emergency_types'),
  helplines('helplines'),
  hospitalsNearby('hospitals_nearby'),
  meProfile('me_profile'),
  lastLocation('last_location');

  const CacheKey(this.key);
  final String key;
}
