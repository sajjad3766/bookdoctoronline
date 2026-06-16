import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../constants/app_constants.dart';
import '../../models/appointment_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/call_provider.dart';
import '../../providers/appointment_provider.dart';
import '../doctor/add_prescription_screen.dart';

class VideoConsultationScreen extends ConsumerStatefulWidget {
  final AppointmentModel appointment;
  final bool isDoctorRole;

  const VideoConsultationScreen({
    super.key,
    required this.appointment,
    required this.isDoctorRole,
  });

  @override
  ConsumerState<VideoConsultationScreen> createState() => _VideoConsultationScreenState();
}

class _VideoConsultationScreenState extends ConsumerState<VideoConsultationScreen> {
  final _messageController = TextEditingController();
  final List<Map<String, String>> _chatMessages = [];
  bool _showChat = false;

  @override
  void initState() {
    super.initState();
    // Start Agora call connection (notifier will auto-detect configurations and fallback to simulation if needed)
    final user = ref.read(authProvider).value;
    if (user != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(callProvider.notifier).initiateCall(
              channelId: widget.appointment.meetingLinkOrChannel,
              userId: user.uid,
            );
      });
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;
    setState(() {
      _chatMessages.add({
        'sender': widget.isDoctorRole ? 'Doctor' : 'Patient',
        'text': _messageController.text.trim(),
        'time': DateTime.now().toIso8601String().substring(11, 16),
      });
    });
    _messageController.clear();
  }

  Future<void> _onHangup() async {
    await ref.read(callProvider.notifier).endCall();
    if (!mounted) return;

    if (widget.isDoctorRole) {
      // Doctor: Navigate to prescription writer page
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => AddPrescriptionScreen(appointment: widget.appointment),
        ),
      );
    } else {
      // Patient: Open Review and Rating dialog before popping
      _showRatingDialog();
    }
  }

  void _showRatingDialog() {
    double selectedRating = 5.0;
    final reviewTextController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('Consultation Completed', textAlign: TextAlign.center),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('How was your consultation experience with the doctor?'),
                  const SizedBox(height: 16),
                  
                  // Stars Selector
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final starVal = index + 1.0;
                      return IconButton(
                        icon: Icon(
                          selectedRating >= starVal ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 32,
                        ),
                        onPressed: () {
                          setStateDialog(() {
                            selectedRating = starVal;
                          });
                        },
                      );
                    }),
                  ),
                  const SizedBox(height: 12),

                  // Review text input
                  TextField(
                    controller: reviewTextController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Write your feedback (optional)...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
              actions: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor),
                  onPressed: () async {
                    Navigator.pop(context); // Close dialog
                    
                    // Submit review to Firestore
                    await ref.read(firestoreServiceProvider).submitDoctorReview(
                          widget.appointment.doctorId,
                          selectedRating,
                          reviewTextController.text.trim(),
                        );
                    
                    ref.read(callProvider.notifier).resetCall();

                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Thank you for your review!')),
                      );
                      Navigator.pop(context); // Exit consultation view
                    }
                  },
                  child: const Text('Submit Review', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _formatDuration(int seconds) {
    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final callState = ref.watch(callProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            // --- VIDEO RENDERING VIEW ---
            callState.status == CallStatus.connecting
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(color: AppConstants.primaryColor),
                        SizedBox(height: 16),
                        Text('Connecting video channel...', style: TextStyle(color: Colors.white)),
                      ],
                    ),
                  )
                : callState.status == CallStatus.active
                    ? (callState.isSimulated
                        ? _buildSimulatedCallBackground()
                        : _buildAgoraCallBackground(callState))
                    : const Center(
                        child: Text('Ending session...', style: TextStyle(color: Colors.white)),
                      ),

            // --- LOCAL PiP PREVIEW (FLOATING PANEL) ---
            if (callState.status == CallStatus.active)
              Positioned(
                top: 20,
                right: 20,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 110,
                    height: 160,
                    color: Colors.grey[900],
                    child: callState.isVideoMuted
                        ? const Center(child: Icon(Icons.videocam_off, color: Colors.white))
                        : (callState.isSimulated
                            ? Image.network(
                                widget.isDoctorRole
                                    ? 'https://images.unsplash.com/photo-1622253692010-333f2da6031d?auto=format&fit=crop&q=80&w=200'
                                    : 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&q=80&w=200',
                                fit: BoxFit.cover,
                              )
                            : AgoraVideoView(
                                controller: VideoViewController(
                                  rtcEngine: ref.read(callServiceProvider).engine!,
                                  canvas: const VideoCanvas(uid: 0),
                                ),
                              )),
                  ),
                ),
              ),

            // --- CALL DURATION OVERLAY (TOP CENTER) ---
            if (callState.status == CallStatus.active)
              Positioned(
                top: 20,
                left: 20,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _formatDuration(callState.durationSeconds),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      if (callState.isSimulated) ...[
                        const SizedBox(width: 6),
                        const Text('(SIMULATED)', style: TextStyle(color: Colors.amber, fontSize: 9, fontWeight: FontWeight.bold)),
                      ]
                    ],
                  ),
                ),
              ),

            // --- CHAT OVERLAY WINDOW TRIGGER (SLIDE PANEL) ---
            if (_showChat) _buildChatOverlayPanel(isDark),

            // --- CALL CONTROLS FLOATING ROW (BOTTOM CENTER) ---
            if (callState.status == CallStatus.active)
              Positioned(
                bottom: 30,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Mic Mute
                    _buildControlButton(
                      icon: callState.isAudioMuted ? Icons.mic_off : Icons.mic,
                      color: callState.isAudioMuted ? Colors.red : Colors.white24,
                      onPressed: () => ref.read(callProvider.notifier).toggleMuteAudio(),
                    ),
                    const SizedBox(width: 16),

                    // Hangup trigger
                    _buildControlButton(
                      icon: Icons.call_end,
                      color: Colors.red,
                      iconSize: 28,
                      onPressed: _onHangup,
                    ),
                    const SizedBox(width: 16),

                    // Camera Enable Mute
                    _buildControlButton(
                      icon: callState.isVideoMuted ? Icons.videocam_off : Icons.videocam,
                      color: callState.isVideoMuted ? Colors.red : Colors.white24,
                      onPressed: () => ref.read(callProvider.notifier).toggleMuteVideo(),
                    ),
                    const SizedBox(width: 16),

                    // Chat Toggle
                    _buildControlButton(
                      icon: Icons.chat,
                      color: _showChat ? AppConstants.primaryColor : Colors.white24,
                      onPressed: () {
                        setState(() {
                          _showChat = !_showChat;
                        });
                      },
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
    double iconSize = 22,
  }) {
    return Container(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: IconButton(
        icon: Icon(icon, color: Colors.white, size: iconSize),
        onPressed: onPressed,
      ),
    );
  }

  // Real Agora Remote stream background renderer
  Widget _buildAgoraCallBackground(CallState state) {
    if (state.remoteUid == null) {
      return const Center(
        child: Text('Waiting for other participant to join...', style: TextStyle(color: Colors.white70)),
      );
    }
    return AgoraVideoView(
      controller: VideoViewController.remote(
        rtcEngine: ref.read(callServiceProvider).engine!,
        canvas: VideoCanvas(uid: state.remoteUid),
        connection: RtcConnection(channelId: widget.appointment.meetingLinkOrChannel),
      ),
    );
  }

  // Simulated animated mockup profile background
  Widget _buildSimulatedCallBackground() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: NetworkImage(
            'https://images.unsplash.com/photo-1579684389782-64d84b5e901a?auto=format&fit=crop&q=80&w=800',
          ),
          fit: BoxFit.cover,
        ),
      ),
      child: Container(
        color: Colors.black45,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.person, color: Colors.white30, size: 80),
            const SizedBox(height: 16),
            Text(
              widget.isDoctorRole ? 'Patient Session Stream Active' : 'Dr. ${widget.appointment.doctorName}',
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Connected via Simulated Video Consultation Mode',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  // Sliding chat panel
  Widget _buildChatOverlayPanel(bool isDark) {
    return Positioned(
      top: 100,
      bottom: 110,
      left: 20,
      right: 20,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppConstants.cardColorDark.withOpacity(0.9) : Colors.white.withOpacity(0.95),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white24),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Live Chat Messages', style: TextStyle(fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => setState(() => _showChat = false),
                )
              ],
            ),
            const Divider(),
            
            // Messages list
            Expanded(
              child: ListView.builder(
                itemCount: _chatMessages.length,
                itemBuilder: (context, index) {
                  final msg = _chatMessages[index];
                  final isMe = msg['sender'] == (widget.isDoctorRole ? 'Doctor' : 'Patient');

                  return Align(
                    alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isMe ? AppConstants.primaryColor : Colors.grey[700],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        msg['text']!,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Inputs row
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(
                      hintText: 'Type messages...',
                      border: InputBorder.none,
                      hintStyle: TextStyle(fontSize: 13),
                    ),
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: AppConstants.primaryColor),
                  onPressed: _sendMessage,
                )
              ],
            )
          ],
        ),
      ),
    );
  }
}
