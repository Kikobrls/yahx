import 'package:dewakoding_presensi/core/helper/prayer_time_helper.dart';
import 'package:dewakoding_presensi/core/helper/notification_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrayerNotificationHelper {
  // Keys untuk SharedPreferences
  static const String _keyPrayerNotificationEnabled = 'prayer_notification_enabled';
  static const String _keyLatitude = 'prayer_latitude';
  static const String _keyLongitude = 'prayer_longitude';
  
  // Notification IDs untuk setiap waktu sholat
  static const int _fajrNotificationId = 100;
  static const int _dhuhrNotificationId = 101;
  static const int _asrNotificationId = 102;
  static const int _maghribNotificationId = 103;
  static const int _ishaNotificationId = 104;

  /// Cek apakah notifikasi sholat diaktifkan
  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyPrayerNotificationEnabled) ?? false;
  }

  /// Aktifkan/nonaktifkan notifikasi sholat
  static Future<void> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyPrayerNotificationEnabled, enabled);
    
    if (!enabled) {
      await cancelAllPrayerNotifications();
    }
  }

  /// Simpan koordinat lokasi
  static Future<void> saveLocation(double latitude, double longitude) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyLatitude, latitude);
    await prefs.setDouble(_keyLongitude, longitude);
  }

  /// Dapatkan koordinat lokasi yang tersimpan
  static Future<Map<String, double>?> getSavedLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final latitude = prefs.getDouble(_keyLatitude);
    final longitude = prefs.getDouble(_keyLongitude);
    
    if (latitude == null || longitude == null) return null;
    
    return {
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  /// Setup notifikasi untuk semua waktu sholat
  static Future<void> schedulePrayerNotifications({
    double? latitude,
    double? longitude,
  }) async {
    try {
      print('🔔 Memulai penjadwalan notifikasi sholat...');
      
      // Cek apakah notifikasi diaktifkan
      final enabled = await isEnabled();
      if (!enabled) {
        print('⚠️ Notifikasi tidak diaktifkan');
        return;
      }

      // Dapatkan koordinat
      double? lat = latitude;
      double? lng = longitude;
      
      if (lat == null || lng == null) {
        final savedLocation = await getSavedLocation();
        if (savedLocation == null) {
          // Jika tidak ada koordinat tersimpan, gunakan lokasi saat ini
          final prayerTimes = await PrayerTimeHelper.getPrayerTimesFromCurrentLocation();
          if (prayerTimes == null) {
            print('❌ Tidak dapat mendapatkan lokasi');
            return;
          }
          
          lat = prayerTimes.coordinates.latitude;
          lng = prayerTimes.coordinates.longitude;
          await saveLocation(lat, lng);
        } else {
          lat = savedLocation['latitude'];
          lng = savedLocation['longitude'];
        }
      }

      print('📍 Lokasi: Lat $lat, Lng $lng');

      // Dapatkan waktu sholat
      final prayerTimes = PrayerTimeHelper.getPrayerTimes(lat!, lng!);

      // Batalkan notifikasi yang ada
      await cancelAllPrayerNotifications();
      print('🗑️ Notifikasi lama dibatalkan');

      // Schedule notifikasi untuk setiap waktu sholat
      await _schedulePrayerNotification(
        id: _fajrNotificationId,
        title: '🕌 Waktu Sholat Subuh',
        body: 'Sudah masuk waktu sholat Subuh',
        prayerTime: prayerTimes.fajr,
      );

      await _schedulePrayerNotification(
        id: _dhuhrNotificationId,
        title: '🕌 Waktu Sholat Dzuhur',
        body: 'Sudah masuk waktu sholat Dzuhur',
        prayerTime: prayerTimes.dhuhr,
      );

      await _schedulePrayerNotification(
        id: _asrNotificationId,
        title: '🕌 Waktu Sholat Ashar',
        body: 'Sudah masuk waktu sholat Ashar',
        prayerTime: prayerTimes.asr,
      );

      await _schedulePrayerNotification(
        id: _maghribNotificationId,
        title: '🕌 Waktu Sholat Maghrib',
        body: 'Sudah masuk waktu sholat Maghrib',
        prayerTime: prayerTimes.maghrib,
      );

      await _schedulePrayerNotification(
        id: _ishaNotificationId,
        title: '🕌 Waktu Sholat Isya',
        body: 'Sudah masuk waktu sholat Isya',
        prayerTime: prayerTimes.isha,
      );
      
      print('✅ Semua notifikasi sholat berhasil dijadwalkan');
    } catch (e) {
      print('❌ Error scheduling prayer notifications: $e');
    }
  }

  /// Schedule notifikasi untuk satu waktu sholat
  static Future<void> _schedulePrayerNotification({
    required int id,
    required String title,
    required String body,
    required DateTime prayerTime,
  }) async {
    try {
      // Schedule notifikasi dengan matchDateTimeComponents.time
      // Ini akan membuat notifikasi berulang setiap hari pada waktu yang sama
      await NotificationHelper.scheduleNotification(
        id: id,
        title: title,
        body: body,
        hour: prayerTime.hour,
        minutes: prayerTime.minute,
      );
      
      print('✅ Notifikasi dijadwalkan: $title pada ${prayerTime.hour}:${prayerTime.minute.toString().padLeft(2, '0')}');
    } catch (e) {
      print('❌ Error scheduling notification for $title: $e');
    }
  }

  /// Batalkan semua notifikasi sholat
  static Future<void> cancelAllPrayerNotifications() async {
    await NotificationHelper.flutterLocalNotificationsPlugin.cancel(_fajrNotificationId);
    await NotificationHelper.flutterLocalNotificationsPlugin.cancel(_dhuhrNotificationId);
    await NotificationHelper.flutterLocalNotificationsPlugin.cancel(_asrNotificationId);
    await NotificationHelper.flutterLocalNotificationsPlugin.cancel(_maghribNotificationId);
    await NotificationHelper.flutterLocalNotificationsPlugin.cancel(_ishaNotificationId);
  }

  /// Inisialisasi notifikasi sholat (dipanggil saat app start)
  static Future<void> initialize() async {
    final enabled = await isEnabled();
    if (enabled) {
      await schedulePrayerNotifications();
    }
  }

  /// Update notifikasi sholat berdasarkan lokasi baru
  static Future<void> updatePrayerNotifications(double latitude, double longitude) async {
    await saveLocation(latitude, longitude);
    await schedulePrayerNotifications(latitude: latitude, longitude: longitude);
  }
}
