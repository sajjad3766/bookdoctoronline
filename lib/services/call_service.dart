import 'dart:convert';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import '../constants/app_constants.dart';

class CallService {
  RtcEngine? _engine;
  bool _isInitialized = false;

  RtcEngine? get engine => _engine;
  bool get isInitialized => _isInitialized;

  // Request mic & camera permissions
  Future<bool> requestPermissions() async {
    final statusCam = await Permission.camera.request();
    final statusMic = await Permission.microphone.request();
    return statusCam.isGranted && statusMic.isGranted;
  }

  // Fetch RTC token from server
  Future<String> fetchRtcToken(String channelName, String uid) async {
    // If the token server URL is default/placeholder, use empty string
    // (Note: In the Agora console, if you disable the primary certificate, tokens are not required and passing empty string works!)
    if (AppConstants.agoraTokenServerUrl.contains('example.com')) {
      debugPrint("Token server URL not configured. Returning empty string (requires testing mode in Agora Console).");
      return "";
    }

    try {
      final url = '${AppConstants.agoraTokenServerUrl}/rtc/$channelName/publisher/uid/$uid';
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['rtcToken'] ?? "";
      } else {
        debugPrint("Agora Token Server returned status: ${response.statusCode}");
        return "";
      }
    } catch (e) {
      debugPrint("Error fetching Agora token: $e");
      return "";
    }
  }

  // Initialize Agora Engine
  Future<void> initAgora() async {
    if (_isInitialized) return;
    try {
      if (AppConstants.agoraAppId.contains('YOUR_AGORA_APP_ID')) {
        debugPrint("Agora App ID is not set. Simulation mode will be used.");
        return;
      }

      final permGranted = await requestPermissions();
      if (!permGranted) {
        throw Exception("Camera or Microphone permission denied");
      }

      _engine = createAgoraRtcEngine();
      await _engine!.initialize(const RtcEngineContext(
        appId: AppConstants.agoraAppId,
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ));

      await _engine!.enableVideo();
      await _engine!.startPreview();
      _isInitialized = true;
      debugPrint("Agora RTC Engine initialized successfully.");
    } catch (e) {
      debugPrint("Error initializing Agora engine: $e");
      _isInitialized = false;
    }
  }

  // Deterministically map an alphanumeric Firebase UID of any length to a positive 31-bit integer
  int _getAgoraUid(String uidStr) {
    int hash = 0;
    for (int i = 0; i < uidStr.length; i++) {
      hash = (31 * hash + uidStr.codeUnitAt(i)) & 0x7FFFFFFF;
    }
    return hash == 0 ? 1 : hash;
  }

  // Join channel method
  Future<void> joinCall({
    required String channelId,
    required String uid,
    required RtcEngineEventHandler handler,
  }) async {
    if (!_isInitialized || _engine == null) {
      await initAgora();
    }

    if (_engine == null) {
      debugPrint("RTC Engine is null. Skipping physical connection (Running in Simulated mode).");
      return;
    }

    try {
      // 1. Fetch secure token
      final token = await fetchRtcToken(channelId, uid);

      // 2. Register event handlers
      _engine!.registerEventHandler(handler);

      // 3. Join the channel
      await _engine!.joinChannel(
        token: token,
        channelId: channelId,
        uid: _getAgoraUid(uid),
        options: const ChannelMediaOptions(
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          publishCameraTrack: true,
          publishMicrophoneTrack: true,
        ),
      );
    } catch (e) {
      debugPrint("Error joining call: $e");
      rethrow;
    }
  }

  // Mute audio
  Future<void> muteLocalAudio(bool mute) async {
    await _engine?.muteLocalAudioStream(mute);
  }

  // Switch camera
  Future<void> switchCamera() async {
    await _engine?.switchCamera();
  }

  // Leave and terminate call
  Future<void> leaveCall() async {
    try {
      await _engine?.leaveChannel();
      await _engine?.stopPreview();
      // Don't release engine completely if we plan to reuse it, just unregister events
      _isInitialized = false;
      _engine = null;
      debugPrint("Left Agora channel.");
    } catch (e) {
      debugPrint("Error leaving call: $e");
    }
  }
}
