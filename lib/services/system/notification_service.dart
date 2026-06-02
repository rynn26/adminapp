import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import '../../models/document_category.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  /// Initialize notification settings
  static Future<void> init() async {
    if (kIsWeb || Platform.isWindows) return; // Not supported on Web or Windows

    tz.initializeTimeZones();

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (details) {
        // Handle notification tap
      },
    );

    // Request permission for Android 13+
    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  /// Show immediate notification
  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (kIsWeb || Platform.isWindows) return;

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'channel_id_1',
      'High Importance Notifications',
      channelDescription: 'Used for important alerts like expiring documents',
      importance: Importance.max,
      priority: Priority.high,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
    );

    await _notificationsPlugin.show(
      id,
      title,
      body,
      details,
    );
  }

  /// Check expiring documents and trigger notifications
  static Future<void> checkForExpiringDocuments(
      List<DocumentItem> docs) async {
    if (kIsWeb || Platform.isWindows) return;

    // Cancel all previous notifications to avoid duplicates
    await _notificationsPlugin.cancelAll();

    int notificationId = 0;
    for (final doc in docs) {
      if (doc.expiryDate != null) {
        final expiry = DateTime.tryParse(doc.expiryDate!) ?? DateTime.now();
        final now = DateTime.now();
        final difference = expiry.difference(now).inDays;

        if (expiry.isAfter(now) && difference <= 7) {
          notificationId++;
          String msg = difference == 0
              ? "Dokumen '${doc.name}' kadaluarsa hari ini!"
              : "Dokumen '${doc.name}' akan kadaluarsa dalam $difference hari.";

          await showNotification(
            id: notificationId,
            title: "Peringatan Dokumen",
            body: msg,
          );
        }
      }
    }
  }
}
