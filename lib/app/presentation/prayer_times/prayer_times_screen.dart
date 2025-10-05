import 'package:flutter/material.dart';
import 'package:adhan/adhan.dart';
import 'package:dewakoding_presensi/core/helper/prayer_time_helper.dart';
import 'package:dewakoding_presensi/core/helper/prayer_notification_helper.dart';
import 'package:dewakoding_presensi/core/helper/notification_helper.dart';
import 'package:intl/intl.dart';

class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  PrayerTimes? _prayerTimes;
  bool _isLoading = true;
  bool _notificationEnabled = false;
  String? _errorMessage;
  Map<String, dynamic>? _nextPrayer;

  @override
  void initState() {
    super.initState();
    _loadPrayerTimes();
    _loadNotificationStatus();
  }

  Future<void> _loadPrayerTimes() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final prayerTimes = await PrayerTimeHelper.getPrayerTimesFromCurrentLocation();
      
      if (prayerTimes == null) {
        setState(() {
          _errorMessage = 'Tidak dapat mengakses lokasi. Pastikan Anda memberikan izin lokasi.';
          _isLoading = false;
        });
        return;
      }

      final nextPrayer = PrayerTimeHelper.getNextPrayer(prayerTimes);

      setState(() {
        _prayerTimes = prayerTimes;
        _nextPrayer = nextPrayer;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Terjadi kesalahan: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadNotificationStatus() async {
    final enabled = await PrayerNotificationHelper.isEnabled();
    setState(() {
      _notificationEnabled = enabled;
    });
  }

  Future<void> _toggleNotification(bool value) async {
    if (value) {
      // Request permission terlebih dahulu
      final hasPermission = await NotificationHelper.isPermissionGranted();
      
      if (!hasPermission) {
        final granted = await NotificationHelper.requestPermission();
        
        if (!granted) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Izin notifikasi diperlukan untuk mengaktifkan pengingat sholat'),
                duration: Duration(seconds: 3),
              ),
            );
          }
          return;
        }
      }
      
      await PrayerNotificationHelper.setEnabled(value);
      
      if (_prayerTimes != null) {
        // Schedule notifikasi
        await PrayerNotificationHelper.schedulePrayerNotifications(
          latitude: _prayerTimes!.coordinates.latitude,
          longitude: _prayerTimes!.coordinates.longitude,
        );
        
        // Get pending notifications untuk debugging
        final pending = await NotificationHelper.getPendingNotifications();
        print('📋 Pending notifications: ${pending.length}');
        for (var notif in pending) {
          print('   - ID: ${notif.id}, Title: ${notif.title}');
        }
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Notifikasi sholat telah diaktifkan (${pending.length} notifikasi dijadwalkan)')),
          );
        }
      }
    } else {
      await PrayerNotificationHelper.setEnabled(value);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Notifikasi sholat telah dinonaktifkan')),
        );
      }
    }
    
    setState(() {
      _notificationEnabled = value;
    });
  }
  
  Future<void> _testNotification() async {
    await NotificationHelper.showTestNotification();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Test notifikasi dikirim! Periksa status bar Anda.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }
  
  Future<void> _testScheduledNotification() async {
    try {
      await NotificationHelper.scheduleTestNotificationIn1Minute();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Notifikasi dijadwalkan untuk 1 menit dari sekarang. Tunggu!'),
            duration: Duration(seconds: 3),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            duration: const Duration(seconds: 3),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  
  Future<void> _showDebugInfo() async {
    final debugInfo = await NotificationHelper.getDebugInfo();
    
    if (mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('🔍 Debug Info Notifikasi'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDebugItem('Izin Notifikasi', debugInfo['hasNotificationPermission'] == true ? '✅ Granted' : '❌ Denied'),
                _buildDebugItem('Exact Alarm', debugInfo['canScheduleExactAlarms'] == true ? '✅ Granted' : '❌ Denied'),
                _buildDebugItem('Notifikasi Pending', '${debugInfo['pendingNotificationsCount']}'),
                _buildDebugItem('Timezone', debugInfo['timezone']),
                _buildDebugItem('Waktu Sekarang', debugInfo['currentTime']),
                const SizedBox(height: 16),
                const Text('Notifikasi Terjadwal:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...(debugInfo['pendingNotifications'] as List).map((notif) => 
                  Padding(
                    padding: const EdgeInsets.only(left: 8, bottom: 4),
                    child: Text('• ID ${notif['id']}: ${notif['title']}', style: const TextStyle(fontSize: 12)),
                  )
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    }
  }
  
  Widget _buildDebugItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 140,
            child: Text('$label:', style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 12))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Waktu Sholat'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPrayerTimes,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadPrayerTimes,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadPrayerTimes,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Card untuk sholat berikutnya
                          if (_nextPrayer != null) ...[
                            _buildNextPrayerCard(),
                            const SizedBox(height: 24),
                          ],

                          // Card pengaturan notifikasi
                          _buildNotificationCard(),
                          const SizedBox(height: 16),
                          
                          // Tombol test notifikasi
                          if (_notificationEnabled) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: _testNotification,
                                    icon: const Icon(Icons.notifications_active, size: 20),
                                    label: const Text('Test Instant'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.orange,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: _testScheduledNotification,
                                    icon: const Icon(Icons.alarm, size: 20),
                                    label: const Text('Test 1 Menit'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ElevatedButton.icon(
                              onPressed: _showDebugInfo,
                              icon: const Icon(Icons.bug_report, size: 20),
                              label: const Text('Lihat Debug Info'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blueGrey,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(double.infinity, 44),
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),

                          // Daftar waktu sholat
                          const Text(
                            'Jadwal Sholat Hari Ini',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            DateFormat('EEEE, dd MMMM yyyy', 'id').format(DateTime.now()),
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Waktu sholat
                          if (_prayerTimes != null) ...[
                            _buildPrayerTimeItem(
                              'Subuh',
                              PrayerTimeHelper.formatPrayerTime(_prayerTimes!.fajr),
                              Icons.wb_twilight,
                              Colors.indigo,
                            ),
                            _buildPrayerTimeItem(
                              'Dzuhur',
                              PrayerTimeHelper.formatPrayerTime(_prayerTimes!.dhuhr),
                              Icons.wb_sunny,
                              Colors.orange,
                            ),
                            _buildPrayerTimeItem(
                              'Ashar',
                              PrayerTimeHelper.formatPrayerTime(_prayerTimes!.asr),
                              Icons.light_mode,
                              Colors.amber,
                            ),
                            _buildPrayerTimeItem(
                              'Maghrib',
                              PrayerTimeHelper.formatPrayerTime(_prayerTimes!.maghrib),
                              Icons.wb_cloudy,
                              Colors.deepOrange,
                            ),
                            _buildPrayerTimeItem(
                              'Isya',
                              PrayerTimeHelper.formatPrayerTime(_prayerTimes!.isha),
                              Icons.nightlight,
                              Colors.deepPurple,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
    );
  }

  Widget _buildNextPrayerCard() {
    if (_nextPrayer == null) return const SizedBox();

    final prayerName = _nextPrayer!['name'] as String;
    final prayerTime = _nextPrayer!['time'] as DateTime;
    final duration = prayerTime.difference(DateTime.now());
    
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);

    return Card(
      elevation: 4,
      color: Colors.red,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const Icon(
              Icons.mosque,
              size: 48,
              color: Colors.white,
            ),
            const SizedBox(height: 12),
            const Text(
              'Sholat Berikutnya',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              prayerName,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              PrayerTimeHelper.formatPrayerTime(prayerTime),
              style: const TextStyle(
                fontSize: 24,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$hours jam $minutes menit lagi',
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Icon(
              _notificationEnabled ? Icons.notifications_active : Icons.notifications_off,
              color: _notificationEnabled ? Colors.red : Colors.grey,
              size: 32,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Notifikasi Sholat',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _notificationEnabled 
                        ? 'Aktif - Anda akan mendapat pengingat saat masuk waktu sholat'
                        : 'Nonaktif',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: _notificationEnabled,
              onChanged: _toggleNotification,
              activeColor: Colors.red,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrayerTimeItem(
    String name,
    String time,
    IconData icon,
    Color color,
  ) {
    bool isCurrentPrayer = false;
    
    if (_nextPrayer != null && _nextPrayer!['name'] == name) {
      isCurrentPrayer = true;
    }

    return Card(
      elevation: isCurrentPrayer ? 3 : 1,
      color: isCurrentPrayer ? color.withOpacity(0.1) : null,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color,
          child: Icon(icon, color: Colors.white, size: 24),
        ),
        title: Text(
          name,
          style: TextStyle(
            fontSize: 18,
            fontWeight: isCurrentPrayer ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        trailing: Text(
          time,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: isCurrentPrayer ? color : Colors.black87,
          ),
        ),
      ),
    );
  }
}
