import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class NotificationService {
  FirebaseMessaging? get _fcm {
    try {
      return FirebaseMessaging.instance;
    } catch (e) {
      debugPrint("Firebase Messaging is not available: $e");
      return null;
    }
  }

  Future<void> initialize() async {
    final messaging = _fcm;
    if (messaging == null) {
      debugPrint("Skipping notification initialization: Firebase Messaging not available.");
      return;
    }
    try {
      // 1. Request notification permissions (required for iOS and Android 13+)
      NotificationSettings settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        debugPrint("User granted notifications permissions.");
      } else {
        debugPrint("User declined or did not grant notifications permissions.");
      }

      // 2. Fetch FCM Token for targeting specific device
      String? token = await messaging.getToken();
      debugPrint("FCM Device Token: $token");

      // 3. Setup message listeners
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint("Received a foreground notification message: ${message.notification?.title}");
        // Here, we can trigger local notifications (e.g., flutter_local_notifications)
      });

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint("Notification clicked and app opened: ${message.data}");
      });
      
      // Background message handler registration occurs in main.dart
    } catch (e) {
      debugPrint("Error initializing Notification Service: $e");
    }
  }

  // Subscribe to topic (e.g., doctor notifications, or specific appointment triggers)
  Future<void> subscribeToTopic(String topic) async {
    final messaging = _fcm;
    if (messaging == null) return;
    try {
      await messaging.subscribeToTopic(topic);
      debugPrint("Subscribed to topic: $topic");
    } catch (e) {
      debugPrint("Error subscribing to topic: $e");
    }
  }

  // Unsubscribe from topic
  Future<void> unsubscribeFromTopic(String topic) async {
    final messaging = _fcm;
    if (messaging == null) return;
    try {
      await messaging.unsubscribeFromTopic(topic);
      debugPrint("Unsubscribed from topic: $topic");
    } catch (e) {
      debugPrint("Error unsubscribing from topic: $e");
    }
  }
}

