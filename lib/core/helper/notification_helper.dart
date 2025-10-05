import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart';
import 'package:timezone/data/latest.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

class NotificationHelper {
  static FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> configurateLocalTimeZone() async {
    try {
      initializeTimeZones();
      final currentTimeZone = await FlutterTimezone.getLocalTimezone();
      // Convert to string jika perlu
      final timezoneString = currentTimeZone.toString();
      setLocalLocation(getLocation(timezoneString));
    } catch (e) {
      // Fallback ke Asia/Jakarta jika terjadi error
      print('Error setting timezone: $e, using Asia/Jakarta as fallback');
      initializeTimeZones();
      setLocalLocation(getLocation('Asia/Jakarta'));
    }
  }

  static initNotification() async {
    await configurateLocalTimeZone();

    // Create Android notification channel
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'prayer_times_channel',
      'Waktu Sholat',
      description: 'Notifikasi pengingat waktu sholat',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    AndroidInitializationSettings androidSetting =
        const AndroidInitializationSettings('@mipmap/ic_launcher');

    DarwinInitializationSettings iosSetting = const DarwinInitializationSettings(
        requestSoundPermission: true,
        requestBadgePermission: true,
        requestAlertPermission: true);
    InitializationSettings setting =
        InitializationSettings(android: androidSetting, iOS: iosSetting);
    await flutterLocalNotificationsPlugin.initialize(setting);
    
    print('✅ Notification system initialized');
  }

  static TZDateTime convertTime(
      int year, int month, int day, int hour, int minutes) {
    return TZDateTime(local, year, month, day, hour, minutes);
  }

  static scheduleNotification(
      {required int id,
      required String title,
      required String body,
      required int hour,
      required int minutes}) async {
    try {
      final now = DateTime.now();
      final scheduledTime = convertTime(now.year, now.month, now.day, hour, minutes);
      
      print('📅 Scheduling notification ID $id for ${scheduledTime.toString()}');
      
      await flutterLocalNotificationsPlugin.zonedSchedule(
          id,
          title,
          body,
          scheduledTime,
          const NotificationDetails(
              android: AndroidNotificationDetails(
                  'prayer_times_channel',
                  'Waktu Sholat',
                  channelDescription: 'Notifikasi pengingat waktu sholat',
                  importance: Importance.max,
                  priority: Priority.high,
                  playSound: true,
                  enableVibration: true,
                  showWhen: true),
              iOS: DarwinNotificationDetails(
                  presentAlert: true, presentBadge: true, presentSound: true)),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time);
      
      print('✅ Notification scheduled successfully');
    } catch (e) {
      print('❌ Error scheduling notification: $e');
      rethrow;
    }
  }

  static cancelAll() async {
    await flutterLocalNotificationsPlugin.cancelAll();
  }
  
  /// Test notification untuk debugging
  static Future<void> showTestNotification() async {
    try {
      await flutterLocalNotificationsPlugin.show(
        999,
        '🔔 Test Notifikasi',
        'Ini adalah test notifikasi. Jika Anda melihat ini, sistem notifikasi bekerja!',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'prayer_times_channel',
            'Waktu Sholat',
            channelDescription: 'Notifikasi pengingat waktu sholat',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
      );
      print('✅ Test notification sent');
    } catch (e) {
      print('❌ Error sending test notification: $e');
    }
  }
  
  /// Get pending notifications untuk debugging
  static Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await flutterLocalNotificationsPlugin.pendingNotificationRequests();
  }
  
  /// Schedule test notification 1 menit dari sekarang
  static Future<void> scheduleTestNotificationIn1Minute() async {
    try {
      final now = DateTime.now();
      final scheduledTime = now.add(const Duration(minutes: 1));
      
      final tzScheduledTime = TZDateTime.from(scheduledTime, local);
      
      print('⏰ Scheduling test notification for: ${scheduledTime.toString()}');
      print('   Current time: ${now.toString()}');
      print('   Timezone: ${local.name}');
      
      await flutterLocalNotificationsPlugin.zonedSchedule(
        888,
        '⏰ Test Notifikasi Terjadwal',
        'Notifikasi ini dijadwalkan 1 menit yang lalu. Jika muncul, sistem scheduling berfungsi!',
        tzScheduledTime,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'prayer_times_channel',
            'Waktu Sholat',
            channelDescription: 'Notifikasi pengingat waktu sholat',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
            showWhen: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      
      print('✅ Test notification scheduled successfully for 1 minute from now');
    } catch (e) {
      print('❌ Error scheduling test notification: $e');
      rethrow;
    }
  }
  
  /// Get detailed notification debug info
  static Future<Map<String, dynamic>> getDebugInfo() async {
    final pending = await getPendingNotifications();
    final hasPermission = await isPermissionGranted();
    
    // Check exact alarm permission (Android 12+)
    bool? canScheduleExactAlarms;
    if (Platform.isAndroid) {
      try {
        canScheduleExactAlarms = await flutterLocalNotificationsPlugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.canScheduleExactNotifications();
      } catch (e) {
        print('Error checking exact alarms: $e');
      }
    }
    
    return {
      'hasNotificationPermission': hasPermission,
      'canScheduleExactAlarms': canScheduleExactAlarms,
      'pendingNotificationsCount': pending.length,
      'pendingNotifications': pending.map((n) => {
        'id': n.id,
        'title': n.title,
        'body': n.body,
      }).toList(),
      'timezone': local.name,
      'currentTime': DateTime.now().toString(),
    };
  }

  static Future<bool> requestPermission() async {
    bool isGranted = false;
    if (Platform.isIOS) {
      isGranted = await flutterLocalNotificationsPlugin
              .resolvePlatformSpecificImplementation<
                  IOSFlutterLocalNotificationsPlugin>()
              ?.requestPermissions(alert: true, sound: true, badge: true) ??
          false;
    } else if (Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin?
          androidFlutterLocalNotificationsPlugin =
          flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      // Request notification permission
      isGranted = await androidFlutterLocalNotificationsPlugin
              ?.requestNotificationsPermission() ??
          false;
      
      // Request exact alarm permission for Android 12+
      if (isGranted) {
        final exactAlarmGranted = await androidFlutterLocalNotificationsPlugin
                ?.requestExactAlarmsPermission() ??
            true;
        print('Exact alarm permission: $exactAlarmGranted');
      }
    }

    return isGranted;
  }

  static Future<bool> isPermissionGranted() async {
    bool isGranted = false;
    if (Platform.isIOS) {
      final permission = await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.checkPermissions();

      isGranted = permission?.isEnabled ?? false;
    } else if (Platform.isAndroid) {
      isGranted = await flutterLocalNotificationsPlugin
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>()
              ?.areNotificationsEnabled() ??
          false;
    }

    return isGranted;
  }
}
