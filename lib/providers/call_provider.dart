import 'dart:async';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/call_service.dart';

enum CallStatus { idle, connecting, active, finished }

class CallState {
  final CallStatus status;
  final int durationSeconds;
  final bool isAudioMuted;
  final bool isVideoMuted;
  final int? remoteUid;
  final String? error;
  final bool isSimulated;

  CallState({
    required this.status,
    this.durationSeconds = 0,
    this.isAudioMuted = false,
    this.isVideoMuted = false,
    this.remoteUid,
    this.error,
    this.isSimulated = false,
  });

  CallState copyWith({
    CallStatus? status,
    int? durationSeconds,
    bool? isAudioMuted,
    bool? isVideoMuted,
    int? remoteUid,
    String? error,
    bool? isSimulated,
  }) {
    return CallState(
      status: status ?? this.status,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      isAudioMuted: isAudioMuted ?? this.isAudioMuted,
      isVideoMuted: isVideoMuted ?? this.isVideoMuted,
      remoteUid: remoteUid ?? this.remoteUid,
      error: error ?? this.error,
      isSimulated: isSimulated ?? this.isSimulated,
    );
  }
}

// Call Service Reference
final callServiceProvider = Provider<CallService>((ref) => CallService());

// Call Controller State Provider
final callProvider = StateNotifierProvider<CallNotifier, CallState>((ref) {
  return CallNotifier(callService: ref.watch(callServiceProvider));
});

class CallNotifier extends StateNotifier<CallState> {
  final CallService _callService;
  Timer? _timer;
  Timer? _fallbackTimer;
  bool _isMock = false;

  CallNotifier({required CallService callService})
      : _callService = callService,
        super(CallState(status: CallStatus.idle));

  Future<void> initiateCall({
    required String channelId,
    required String userId,
    bool simulate = false,
  }) async {
    state = CallState(status: CallStatus.connecting, isSimulated: simulate);
    _isMock = simulate;

    if (simulate) {
      // Direct Mock Call Session (for testing without keys / on simulator)
      await Future.delayed(const Duration(seconds: 2));
      state = state.copyWith(status: CallStatus.active, remoteUid: 4567);
      _startTimer();
      return;
    }

    // Start fallback timer
    _fallbackTimer?.cancel();
    _fallbackTimer = Timer(const Duration(seconds: 5), () {
      if (state.status == CallStatus.connecting) {
        debugPrint("Agora connection timeout (5s). Falling back to Call Simulation Mode.");
        _isMock = true;
        _callService.leaveCall();
        state = state.copyWith(
          status: CallStatus.active,
          remoteUid: 4567,
          isSimulated: true,
        );
        _startTimer();
      }
    });

    try {
      await _callService.initAgora();
      
      if (!_callService.isInitialized || _callService.engine == null) {
        // If Agora hardware initialization fails (e.g. running inside simulator), auto-fallback to simulated call
        debugPrint("Agora physical initialization not available. Auto-switching to Call Simulation Mode.");
        _fallbackTimer?.cancel();
        _isMock = true;
        state = state.copyWith(status: CallStatus.active, remoteUid: 4567, isSimulated: true);
        _startTimer();
        return;
      }

      await _callService.joinCall(
        channelId: channelId,
        uid: userId,
        handler: RtcEngineEventHandler(
          onJoinChannelSuccess: (connection, elapsed) {
            debugPrint("Logged-in user joined Agora channel: ${connection.channelId}");
            _fallbackTimer?.cancel();
            state = state.copyWith(status: CallStatus.active);
            _startTimer();
          },
          onUserJoined: (connection, remoteUid, elapsed) {
            debugPrint("Remote doctor/patient user joined Agora: $remoteUid");
            state = state.copyWith(status: CallStatus.active, remoteUid: remoteUid);
          },
          onUserOffline: (connection, remoteUid, reason) {
            debugPrint("Remote user went offline: $remoteUid");
            endCall();
          },
          onError: (err, msg) {
            debugPrint("Agora Error code: $err, message: $msg");
            if (state.status == CallStatus.connecting) {
              _fallbackTimer?.cancel();
              debugPrint("Agora error during connection. Auto-switching to Call Simulation Mode.");
              _isMock = true;
              _callService.leaveCall();
              state = state.copyWith(
                status: CallStatus.active,
                remoteUid: 4567,
                isSimulated: true,
                error: null,
              );
              _startTimer();
            } else {
              state = state.copyWith(error: "Agora Error: $msg");
            }
          },
        ),
      );
    } catch (e) {
      _fallbackTimer?.cancel();
      debugPrint("Agora connection failed: $e. Falling back to Call Simulation Mode.");
      _isMock = true;
      state = state.copyWith(
        status: CallStatus.active,
        remoteUid: 4567,
        isSimulated: true,
      );
      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      state = state.copyWith(durationSeconds: state.durationSeconds + 1);
    });
  }

  Future<void> toggleMuteAudio() async {
    final newMute = !state.isAudioMuted;
    if (!_isMock) {
      await _callService.muteLocalAudio(newMute);
    }
    state = state.copyWith(isAudioMuted: newMute);
  }

  Future<void> toggleMuteVideo() async {
    final newMute = !state.isVideoMuted;
    if (!_isMock) {
      await _callService.engine?.muteLocalVideoStream(newMute);
    }
    state = state.copyWith(isVideoMuted: newMute);
  }

  Future<void> switchCamera() async {
    if (!_isMock) {
      await _callService.switchCamera();
    }
  }

  Future<void> endCall() async {
    _timer?.cancel();
    _timer = null;
    _fallbackTimer?.cancel();
    _fallbackTimer = null;
    if (!_isMock) {
      await _callService.leaveCall();
    }
    state = state.copyWith(status: CallStatus.finished);
  }

  void resetCall() {
    state = CallState(status: CallStatus.idle);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _fallbackTimer?.cancel();
    super.dispose();
  }
}
