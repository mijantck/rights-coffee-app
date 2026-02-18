import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:audioplayers/audioplayers.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (details) {
        debugPrint('Notification tapped: ${details.payload}');
      },
    );

    // Create normal notification channel
    const normalChannel = AndroidNotificationChannel(
      'order_channel',
      'Order Notifications',
      description: 'Notifications for new orders',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    // Create urgent notification channel with custom alarm sound
    const urgentChannel = AndroidNotificationChannel(
      'urgent_order_channel',
      'Urgent Order Notifications',
      description: 'Urgent notifications for orders targeted to you',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
      enableLights: true,
      sound: RawResourceAndroidNotificationSound('alarm'),
    );

    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(normalChannel);
    await androidPlugin?.createNotificationChannel(urgentChannel);

    // Configure audio player
    await _audioPlayer.setReleaseMode(ReleaseMode.stop);

    _isInitialized = true;
    debugPrint('NotificationService initialized');
  }

  Future<bool> requestPermissions() async {
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      final granted = await androidPlugin.requestNotificationsPermission();
      debugPrint('Android notification permission granted: $granted');
      return granted ?? false;
    }

    final iosPlugin = _notifications
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();

    if (iosPlugin != null) {
      final granted = await iosPlugin.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      debugPrint('iOS notification permission granted: $granted');
      return granted ?? false;
    }

    return true;
  }

  Future<void> showOrderNotification({
    required String title,
    required String body,
    String? payload,
    bool playAlarmSound = false,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }

    NotificationDetails details;

    if (playAlarmSound) {
      // Urgent notification with alarm sound
      const androidDetails = AndroidNotificationDetails(
        'urgent_order_channel',
        'Urgent Order Notifications',
        channelDescription: 'Urgent notifications for orders targeted to you',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('alarm'),
        enableVibration: true,
        icon: '@mipmap/ic_launcher',
        fullScreenIntent: true,
        category: AndroidNotificationCategory.alarm,
        visibility: NotificationVisibility.public,
        ongoing: false,
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        interruptionLevel: InterruptionLevel.timeSensitive,
      );

      details = const NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      // Also play audio for extra attention
      _playAlarmSound();
    } else {
      // Normal notification
      const androidDetails = AndroidNotificationDetails(
        'order_channel',
        'Order Notifications',
        channelDescription: 'Notifications for new orders',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        icon: '@mipmap/ic_launcher',
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      details = const NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );
    }

    final id = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    await _notifications.show(
      id,
      title,
      body,
      details,
      payload: payload,
    );

    debugPrint('Notification shown (urgent: $playAlarmSound): $title - $body');
  }

  Future<void> _playAlarmSound() async {
    try {
      await _audioPlayer.setVolume(1.0);
      await _audioPlayer.play(AssetSource('sounds/alarm.mp3'));
      debugPrint('Alarm sound playing');
    } catch (e) {
      debugPrint('Could not play alarm sound: $e');
    }
  }

  Future<void> stopAlarm() async {
    await _audioPlayer.stop();
  }

  void dispose() {
    _audioPlayer.dispose();
  }
}
