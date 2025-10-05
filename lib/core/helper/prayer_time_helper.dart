import 'package:adhan/adhan.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';

class PrayerTimeHelper {
  // Metode kalkulasi waktu sholat (Indonesia umumnya menggunakan MWL)
  static CalculationMethod calculationMethod = CalculationMethod.muslim_world_league;
  
  // Madhab (Indonesia umumnya menggunakan Shafi)
  static Madhab madhab = Madhab.shafi;

  /// Mendapatkan waktu sholat untuk hari ini berdasarkan koordinat
  static PrayerTimes getPrayerTimes(double latitude, double longitude) {
    final myCoordinates = Coordinates(latitude, longitude);
    final params = calculationMethod.getParameters();
    params.madhab = madhab;
    
    final prayerTimes = PrayerTimes.today(myCoordinates, params);
    return prayerTimes;
  }

  /// Mendapatkan waktu sholat dari lokasi saat ini
  static Future<PrayerTimes?> getPrayerTimesFromCurrentLocation() async {
    try {
      // Cek permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return null;
      }

      // Dapatkan posisi saat ini
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      return getPrayerTimes(position.latitude, position.longitude);
    } catch (e) {
      return null;
    }
  }

  /// Format waktu sholat ke string
  static String formatPrayerTime(DateTime time) {
    return DateFormat('HH:mm').format(time);
  }

  /// Dapatkan semua waktu sholat dalam format Map
  static Map<String, String> getAllPrayerTimesFormatted(PrayerTimes prayerTimes) {
    return {
      'Subuh': formatPrayerTime(prayerTimes.fajr),
      'Dzuhur': formatPrayerTime(prayerTimes.dhuhr),
      'Ashar': formatPrayerTime(prayerTimes.asr),
      'Maghrib': formatPrayerTime(prayerTimes.maghrib),
      'Isya': formatPrayerTime(prayerTimes.isha),
    };
  }

  /// Dapatkan waktu sholat berikutnya
  static Map<String, dynamic>? getNextPrayer(PrayerTimes prayerTimes) {
    final now = DateTime.now();
    
    final prayers = [
      {'name': 'Subuh', 'time': prayerTimes.fajr},
      {'name': 'Dzuhur', 'time': prayerTimes.dhuhr},
      {'name': 'Ashar', 'time': prayerTimes.asr},
      {'name': 'Maghrib', 'time': prayerTimes.maghrib},
      {'name': 'Isya', 'time': prayerTimes.isha},
    ];

    for (var prayer in prayers) {
      if ((prayer['time'] as DateTime).isAfter(now)) {
        return prayer;
      }
    }

    // Jika sudah lewat Isya, return Subuh besok
    final tomorrow = now.add(Duration(days: 1));
    final myCoordinates = Coordinates(
      prayerTimes.coordinates.latitude,
      prayerTimes.coordinates.longitude,
    );
    final params = calculationMethod.getParameters();
    params.madhab = madhab;
    
    final tomorrowPrayer = PrayerTimes(myCoordinates, DateComponents.from(tomorrow), params);
    
    return {
      'name': 'Subuh',
      'time': tomorrowPrayer.fajr,
    };
  }

  /// Hitung durasi hingga sholat berikutnya
  static Duration? getTimeUntilNextPrayer(PrayerTimes prayerTimes) {
    final nextPrayer = getNextPrayer(prayerTimes);
    if (nextPrayer == null) return null;
    
    final now = DateTime.now();
    final prayerTime = nextPrayer['time'] as DateTime;
    
    return prayerTime.difference(now);
  }

  /// Dapatkan nama sholat dari DateTime
  static String? getPrayerName(PrayerTimes prayerTimes, DateTime time) {
    final prayers = [
      {'name': 'Subuh', 'time': prayerTimes.fajr},
      {'name': 'Dzuhur', 'time': prayerTimes.dhuhr},
      {'name': 'Ashar', 'time': prayerTimes.asr},
      {'name': 'Maghrib', 'time': prayerTimes.maghrib},
      {'name': 'Isya', 'time': prayerTimes.isha},
    ];

    for (var prayer in prayers) {
      final prayerTime = prayer['time'] as DateTime;
      if (prayerTime.hour == time.hour && prayerTime.minute == time.minute) {
        return prayer['name'] as String;
      }
    }

    return null;
  }

  /// Cek apakah sekarang waktu sholat
  static bool isTimeForPrayer(PrayerTimes prayerTimes) {
    final now = DateTime.now();
    final prayers = [
      prayerTimes.fajr,
      prayerTimes.dhuhr,
      prayerTimes.asr,
      prayerTimes.maghrib,
      prayerTimes.isha,
    ];

    for (var prayerTime in prayers) {
      if (prayerTime.hour == now.hour && prayerTime.minute == now.minute) {
        return true;
      }
    }

    return false;
  }
}
