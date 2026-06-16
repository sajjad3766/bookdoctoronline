import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../constants/app_constants.dart';
import '../../models/user_model.dart';
import '../../models/doctor_model.dart';
import '../../models/appointment_model.dart';
import '../../models/admin_model.dart';
import '../../models/payout_model.dart';
import '../../models/support_ticket_model.dart';
import '../../models/platform_settings_model.dart';
import '../../models/notification_log_model.dart';
import '../../services/firestore_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/admin_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../auth/role_selection_screen.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  String _currentTab = 'Dashboard';
  String _actingRole = 'super_admin'; // 'super_admin' | 'moderator' | 'finance_admin'
  bool _isSidebarCollapsed = false;
  bool _isSeeding = false;

  // Temp form controllers
  final _specialtyNameCtrl = TextEditingController();
  final _specialtyOrderCtrl = TextEditingController();
  final _cityNameCtrl = TextEditingController();
  final _faqQuestionCtrl = TextEditingController();
  final _faqAnswerCtrl = TextEditingController();
  final _faqCategoryCtrl = TextEditingController(text: 'Booking');
  
  final _promoCodeCtrl = TextEditingController();
  final _promoValueCtrl = TextEditingController();
  final _promoLimitCtrl = TextEditingController();
  String _promoType = 'percentage';

  final _notifTitleCtrl = TextEditingController();
  final _notifBodyCtrl = TextEditingController();
  String _notifAudience = 'all_patients';
  final _notifUserIdCtrl = TextEditingController();
  String _notifDeepLink = 'booking';

  // Support reply controller
  final _replyCtrl = TextEditingController();

  // Settings controllers
  final _commissionCtrl = TextEditingController();
  final _minWithdrawalCtrl = TextEditingController();
  final _cancellationCtrl = TextEditingController();
  final _durationCtrl = TextEditingController();
  bool _enableRecording = true;

  @override
  void dispose() {
    _specialtyNameCtrl.dispose();
    _specialtyOrderCtrl.dispose();
    _cityNameCtrl.dispose();
    _faqQuestionCtrl.dispose();
    _faqAnswerCtrl.dispose();
    _faqCategoryCtrl.dispose();
    _promoCodeCtrl.dispose();
    _promoValueCtrl.dispose();
    _promoLimitCtrl.dispose();
    _notifTitleCtrl.dispose();
    _notifBodyCtrl.dispose();
    _notifUserIdCtrl.dispose();
    _replyCtrl.dispose();
    _commissionCtrl.dispose();
    _minWithdrawalCtrl.dispose();
    _cancellationCtrl.dispose();
    _durationCtrl.dispose();
    super.dispose();
  }

  // Seeding sample data to Firestore for a fully populated visual sandbox experience
  Future<void> _seedDemoData() async {
    setState(() => _isSeeding = true);
    try {
      final firestore = ref.read(firestoreServiceProvider);

      // Seed 5 Patients
      final patients = [
        UserModel(uid: 'p_1', role: 'patient', name: 'Zainab Bibi', email: 'zainab@test.com', phone: '+923001112221', profilePic: 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=100', city: 'Karachi', age: 24, gender: 'Female'),
        UserModel(uid: 'p_2', role: 'patient', name: 'Muhammad Ali', email: 'ali@test.com', phone: '+923214445552', profilePic: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=100', city: 'Lahore', age: 31, gender: 'Male'),
        UserModel(uid: 'p_3', role: 'patient', name: 'Sana Khan', email: 'sana@test.com', phone: '+923337778883', profilePic: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=100', city: 'Islamabad', age: 28, gender: 'Female'),
        UserModel(uid: 'p_4', role: 'patient', name: 'Hamza Sheikh', email: 'hamza@test.com', phone: '+923459990004', profilePic: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=100', city: 'Peshawar', age: 45, gender: 'Male'),
        UserModel(uid: 'p_5', role: 'patient', name: 'Ayesha Omer', email: 'ayesha@test.com', phone: '+923126665555', profilePic: 'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=100', city: 'Faisalabad', age: 37, gender: 'Female'),
      ];
      for (var p in patients) {
        await firestore.saveUserProfile(p);
      }

      // Seed 3 Active Doctors and 2 Pending Approval Doctors
      final activeDoctors = [
        DoctorModel(doctorId: 'd_1', name: 'Dr. Sajjad Ahmed', specialty: 'Cardiologist', qualification: 'MBBS, FCPS (Cardiology)', experienceYears: 12, consultationFee: 1500, rating: 4.8, totalReviews: 14, availableSlots: [
          DateTime.now().add(const Duration(days: 1)).copyWith(hour: 10, minute: 0).toIso8601String(),
          DateTime.now().add(const Duration(days: 1)).copyWith(hour: 11, minute: 0).toIso8601String(),
        ], gender: 'Male', profilePic: 'https://images.unsplash.com/photo-1612349317150-e413f6a5b16d?w=200', status: 'active', isVerified: true),
        DoctorModel(doctorId: 'd_2', name: 'Dr. Usama', specialty: 'Dermatologist', qualification: 'MBBS, MCPS (Dermatology)', experienceYears: 8, consultationFee: 1200, rating: 4.6, totalReviews: 9, availableSlots: [
          DateTime.now().add(const Duration(days: 1)).copyWith(hour: 14, minute: 0).toIso8601String(),
        ], gender: 'Male', profilePic: 'https://images.unsplash.com/photo-1537368910025-700350fe46c7?w=200', status: 'active', isVerified: true),
        DoctorModel(doctorId: 'd_3', name: 'Dr. Maryam Nawaz', specialty: 'Gynecologist', qualification: 'MBBS, FRCOG', experienceYears: 15, consultationFee: 2000, rating: 4.9, totalReviews: 22, availableSlots: [], gender: 'Female', profilePic: 'https://images.unsplash.com/photo-1594824813573-246434de83fb?w=200', status: 'active', isVerified: true),
      ];
      final pendingDoctors = [
        DoctorModel(doctorId: 'd_pending_1', name: 'Dr. Faraz Khan', specialty: 'Neurologist', qualification: 'MBBS, MD (Neurology)', experienceYears: 6, consultationFee: 1800, rating: 0.0, totalReviews: 0, availableSlots: [], gender: 'Male', profilePic: 'https://images.unsplash.com/photo-1622253692010-333f2da6031d?w=200', status: 'pending', isVerified: false),
        DoctorModel(doctorId: 'd_pending_2', name: 'Dr. Sara Gill', specialty: 'Pediatrician', qualification: 'MBBS, FCPS (Pediatrics)', experienceYears: 5, consultationFee: 1000, rating: 0.0, totalReviews: 0, availableSlots: [], gender: 'Female', profilePic: 'https://images.unsplash.com/photo-1559839734-2b71ea197ec2?w=200', status: 'pending', isVerified: false),
      ];
      
      for (var d in activeDoctors) {
        await firestore.saveUserProfile(UserModel(uid: d.doctorId, role: 'doctor', name: d.name, email: '${d.doctorId}@test.com', phone: '+923000000000', profilePic: d.profilePic, city: 'Karachi', age: 35, gender: d.gender));
        await firestore.saveDoctorProfile(d);
      }
      for (var d in pendingDoctors) {
        await firestore.saveUserProfile(UserModel(uid: d.doctorId, role: 'doctor', name: d.name, email: '${d.doctorId}@test.com', phone: '+923000000000', profilePic: d.profilePic, city: 'Lahore', age: 32, gender: d.gender));
        await firestore.saveDoctorProfile(d);
      }

      // Seed 5 Appointments
      final appointments = [
        AppointmentModel(appointmentId: 'appt_1', patientId: 'p_1', patientName: 'Zainab Bibi', doctorId: 'd_1', doctorName: 'Dr. Sajjad Ahmed', doctorSpecialty: 'Cardiologist', dateTime: DateTime.now().subtract(const Duration(days: 2)), status: 'completed', paymentId: 'stripe_tx_111', paymentStatus: 'paid', consultationType: 'video', meetingLinkOrChannel: 'channel_1', reasonForVisit: 'Chest tightness and palpitations', prescriptionUrl: 'https://sehatkahani-prescriptions.example.com/rx_101.pdf'),
        AppointmentModel(appointmentId: 'appt_2', patientId: 'p_2', patientName: 'Muhammad Ali', doctorId: 'd_2', doctorName: 'Dr. Usama', doctorSpecialty: 'Dermatologist', dateTime: DateTime.now().subtract(const Duration(days: 1)), status: 'completed', paymentId: 'paymob_wallet_222', paymentStatus: 'paid', consultationType: 'video', meetingLinkOrChannel: 'channel_2', reasonForVisit: 'Severe skin rash and itching'),
        AppointmentModel(appointmentId: 'appt_3', patientId: 'p_3', patientName: 'Sana Khan', doctorId: 'd_1', doctorName: 'Dr. Sajjad Ahmed', doctorSpecialty: 'Cardiologist', dateTime: DateTime.now().add(const Duration(hours: 4)), status: 'paid', paymentId: 'stripe_tx_333', paymentStatus: 'paid', consultationType: 'video', meetingLinkOrChannel: 'channel_3', reasonForVisit: 'Follow up blood pressure check'),
        AppointmentModel(appointmentId: 'appt_4', patientId: 'p_4', patientName: 'Hamza Sheikh', doctorId: 'd_3', doctorName: 'Dr. Maryam Nawaz', doctorSpecialty: 'Gynecologist', dateTime: DateTime.now().add(const Duration(days: 1)), status: 'paid', paymentId: 'EP_TID_98765', paymentStatus: 'paid', consultationType: 'video', meetingLinkOrChannel: 'channel_4', reasonForVisit: 'General checkup for spouse'),
        AppointmentModel(appointmentId: 'appt_5', patientId: 'p_5', patientName: 'Ayesha Omer', doctorId: 'd_2', doctorName: 'Dr. Usama', doctorSpecialty: 'Dermatologist', dateTime: DateTime.now().subtract(const Duration(days: 3)), status: 'cancelled', paymentId: 'EP_TID_555', paymentStatus: 'refunded', consultationType: 'video', meetingLinkOrChannel: 'channel_5', reasonForVisit: 'Acne breakout consulting'),
      ];
      for (var appt in appointments) {
        await FirebaseFirestore.instance.collection('appointments').doc(appt.appointmentId).set(appt.toMap());
      }

      // Seed 2 Payout logs
      final payouts = [
        PayoutModel(payoutId: 'pay_1', doctorId: 'd_1', doctorName: 'Dr. Sajjad Ahmed', amount: 5000, status: 'processed', paymentMethod: 'bank_transfer', accountDetails: {'bank': 'Habib Bank Limited', 'account_no': 'PK12HABB0009988776655'}, processedAt: DateTime.now().subtract(const Duration(days: 5)), processedBy: 'mock_admin_uid'),
        PayoutModel(payoutId: 'pay_2', doctorId: 'd_2', doctorName: 'Dr. Usama', amount: 3500, status: 'pending', paymentMethod: 'easypaisa', accountDetails: {'mobile_no': '03001234567'}, processedAt: null, processedBy: null),
      ];
      for (var pay in payouts) {
        await firestore.savePayout(pay);
      }

      // Seed 3 Support Tickets
      final tickets = [
        SupportTicketModel(ticketId: 't_1', userId: 'p_1', userName: 'Zainab Bibi', userRole: 'patient', subject: 'Refund delay', category: 'payment', priority: 'high', status: 'open', messages: [
          TicketMessage(senderId: 'p_1', senderName: 'Zainab Bibi', message: 'I cancelled my appointment on Monday but haven\'t received the EasyPaisa refund yet.', timestamp: DateTime.now().subtract(const Duration(hours: 12))),
        ]),
        SupportTicketModel(ticketId: 't_2', userId: 'd_2', userName: 'Dr. Usama', userRole: 'doctor', subject: 'Camera not initializing in call', category: 'technical', priority: 'medium', status: 'in_progress', messages: [
          TicketMessage(senderId: 'd_2', senderName: 'Dr. Usama', message: 'In my last video consultation, the patient was unable to see my webcam stream.', timestamp: DateTime.now().subtract(const Duration(hours: 8))),
          TicketMessage(senderId: 'admin', senderName: 'Super Admin', message: 'Please ensure you have granted camera permissions in the browser or mobile app settings.', timestamp: DateTime.now().subtract(const Duration(hours: 7))),
        ]),
        SupportTicketModel(ticketId: 't_3', userId: 'p_3', userName: 'Sana Khan', userRole: 'patient', subject: 'Promo code error', category: 'other', priority: 'low', status: 'resolved', messages: [
          TicketMessage(senderId: 'p_3', senderName: 'Sana Khan', message: 'I tried using code HEALTH20 but it said invalid promo code.', timestamp: DateTime.now().subtract(const Duration(days: 2))),
        ], resolvedAt: DateTime.now().subtract(const Duration(days: 1)), resolutionNote: 'Promo code had expired. Offered alternative discount code.'),
      ];
      for (var t in tickets) {
        await firestore.saveSupportTicket(t);
      }

      // Seed content defaults
      await firestore.saveSpecialty('Cardiologist', {'display_order': 1, 'fee_min': 1000, 'fee_max': 3000});
      await firestore.saveSpecialty('Gynecologist', {'display_order': 2, 'fee_min': 1200, 'fee_max': 3500});
      await firestore.saveSpecialty('Dermatologist', {'display_order': 3, 'fee_min': 800, 'fee_max': 2500});
      
      await firestore.saveCity('Karachi', {'is_active': true});
      await firestore.saveCity('Lahore', {'is_active': true});
      await firestore.saveCity('Islamabad', {'is_active': true});

      await firestore.saveFAQ('faq_1', {'question': 'How do I request a refund?', 'answer': 'You can cancel any appointment up to 2 hours before the scheduled time for a full automatic refund.', 'category': 'Payment'});
      await firestore.saveFAQ('faq_2', {'question': 'Can I join video calls on web?', 'answer': 'Yes, our platform supports video consultations across both Chrome/Safari browsers and mobile apps.', 'category': 'Video Call'});

      await firestore.savePromoCode('SAVE20', {'discount_type': 'percentage', 'discount_value': 20, 'valid_until': DateTime.now().add(const Duration(days: 30)).toIso8601String(), 'usage_limit': 100, 'used_count': 12, 'min_fee': 500});

      // Set platform settings defaults
      await firestore.savePlatformSettings(PlatformSettingsModel(
        settingId: 'platform_config',
        commissionPercentage: 20,
        minWithdrawalAmount: 1000,
        cancellationHoursBefore: 2,
        maxCallDurationMinutes: 60,
        enableCallRecording: true,
        allowCallAtAnyTime: false,
        deactivateCallOption: false,
      ));

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Demo sandbox database seeded successfully! Refreshing views.')),
      );

      // Invalidate all providers to reload views
      ref.invalidate(adminPatientsProvider);
      ref.invalidate(adminDoctorsProvider);
      ref.invalidate(adminAppointmentsProvider);
      ref.invalidate(adminPayoutsProvider);
      ref.invalidate(adminSupportTicketsProvider);
      ref.invalidate(adminPlatformSettingsProvider);
      ref.invalidate(adminSpecialtiesProvider);
      ref.invalidate(adminCitiesProvider);
      ref.invalidate(adminFAQsProvider);
      ref.invalidate(adminPromoCodesProvider);

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to seed database: $e')),
      );
    } finally {
      setState(() => _isSeeding = false);
    }
  }

  // Check permissions based on current acting role
  bool _hasPermission(String permission) {
    if (_actingRole == 'super_admin') return true;
    if (_actingRole == 'moderator') {
      return ['manage_doctors', 'manage_patients', 'view_reports', 'manage_notifications', 'view_tickets'].contains(permission);
    }
    if (_actingRole == 'finance_admin') {
      return ['manage_patients', 'view_reports', 'manage_payouts'].contains(permission);
    }
    return false;
  }

  // Fetch navigation items based on role
  List<Map<String, dynamic>> _getNavItems() {
    final allItems = [
      {'title': 'Dashboard', 'icon': Icons.dashboard, 'perm': 'view_reports'},
      {'title': 'Doctor Approvals', 'icon': Icons.verified_user, 'perm': 'manage_doctors'},
      {'title': 'Doctors List', 'icon': Icons.medical_services, 'perm': 'manage_doctors'},
      {'title': 'Patient Registry', 'icon': Icons.people, 'perm': 'manage_patients'},
      {'title': 'Appointments Log', 'icon': Icons.calendar_month, 'perm': 'view_reports'},
      {'title': 'Payouts & Earnings', 'icon': Icons.account_balance_wallet, 'perm': 'manage_payouts'},
      {'title': 'Content Management', 'icon': Icons.article, 'perm': 'manage_doctors'},
      {'title': 'Support Tickets', 'icon': Icons.support_agent, 'perm': 'view_tickets'},
      {'title': 'Notifications', 'icon': Icons.campaign, 'perm': 'manage_notifications'},
      {'title': 'Platform Settings', 'icon': Icons.settings, 'perm': 'platform_settings'},
      {'title': 'Reports Export', 'icon': Icons.cloud_download, 'perm': 'view_reports'},
    ];

    // Filter based on acting role permissions
    if (_actingRole == 'super_admin') return allItems;
    if (_actingRole == 'moderator') {
      return allItems.where((item) {
        return item['title'] != 'Payouts & Earnings' &&
            item['title'] != 'Platform Settings';
      }).toList();
    }
    if (_actingRole == 'finance_admin') {
      return allItems.where((item) {
        return ['Dashboard', 'Patient Registry', 'Payouts & Earnings', 'Reports Export'].contains(item['title']);
      }).toList();
    }
    return [];
  }

  @override
  Widget build(BuildContext context) {
    final navItems = _getNavItems();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 950;

    // Build central view based on selected tab
    Widget contentBody;
    switch (_currentTab) {
      case 'Dashboard':
        contentBody = const DashboardOverviewView();
        break;
      case 'Doctor Approvals':
        contentBody = const DoctorApprovalsView();
        break;
      case 'Doctors List':
        contentBody = const DoctorsListView();
        break;
      case 'Patient Registry':
        contentBody = const PatientRegistryView();
        break;
      case 'Appointments Log':
        contentBody = const AppointmentsLogView();
        break;
      case 'Payouts & Earnings':
        contentBody = PayoutsEarningsView(actingRole: _actingRole);
        break;
      case 'Content Management':
        contentBody = const ContentManagementView();
        break;
      case 'Support Tickets':
        contentBody = SupportTicketsView(replyCtrl: _replyCtrl);
        break;
      case 'Notifications':
        contentBody = NotificationsView(
          titleCtrl: _notifTitleCtrl,
          bodyCtrl: _notifBodyCtrl,
          userIdCtrl: _notifUserIdCtrl,
          audience: _notifAudience,
          deepLink: _notifDeepLink,
          onAudienceChanged: (val) => setState(() => _notifAudience = val!),
          onDeepLinkChanged: (val) => setState(() => _notifDeepLink = val!),
        );
        break;
      case 'Platform Settings':
        contentBody = PlatformSettingsView(
          commissionCtrl: _commissionCtrl,
          minWithdrawalCtrl: _minWithdrawalCtrl,
          cancellationCtrl: _cancellationCtrl,
          durationCtrl: _durationCtrl,
        );
        break;
      case 'Reports Export':
        contentBody = const ReportsExportView();
        break;
      default:
        contentBody = const DashboardOverviewView();
    }

    // Header Widget
    final header = Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppConstants.cardColorDark : Colors.white,
        border: Border(bottom: BorderSide(color: isDark ? Colors.grey[800]! : Colors.grey[200]!)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              if (!isDesktop)
                Builder(
                  builder: (context) => IconButton(
                    icon: const Icon(Icons.menu),
                    onPressed: () => Scaffold.of(context).openDrawer(),
                  ),
                ),
              Text(
                _currentTab,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          
          // Seeding and Role toggle controls
          Row(
            children: [
              if (isDesktop) ...[
                if (_isSeeding)
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.purple),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: _seedDemoData,
                    icon: const Icon(Icons.cloud_sync, size: 16),
                    label: const Text('Seed Sandbox Data', style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.purple,
                      side: const BorderSide(color: Colors.purple),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                const SizedBox(width: 16),
                
                // Acting Role selector dropdown
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.purple.withOpacity(0.5)),
                    color: Colors.purple.withOpacity(0.05),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _actingRole,
                      items: const [
                        DropdownMenuItem(value: 'super_admin', child: Text('Super Admin', style: TextStyle(fontWeight: FontWeight.bold))),
                        DropdownMenuItem(value: 'moderator', child: Text('Moderator', style: TextStyle(fontWeight: FontWeight.bold))),
                        DropdownMenuItem(value: 'finance_admin', child: Text('Finance Admin', style: TextStyle(fontWeight: FontWeight.bold))),
                      ],
                      onChanged: (val) {
                        setState(() {
                          _actingRole = val!;
                          // Make sure active tab is allowed in the new role
                          final newItems = _getNavItems();
                          final exists = newItems.any((item) => item['title'] == _currentTab);
                          if (!exists && newItems.isNotEmpty) {
                            _currentTab = newItems.first['title'];
                          }
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 16),
              ],
              
              // Logout
              IconButton(
                icon: const Icon(Icons.logout, color: Colors.redAccent),
                tooltip: 'Log Out',
                onPressed: () async {
                  await ref.read(authProvider.notifier).signOut();
                  if (mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => const RoleSelectionScreen()),
                      (route) => false,
                    );
                  }
                },
              ),
            ],
          )
        ],
      ),
    );

    // Navigation Sidebar content helper
    Widget sidebarContent() {
      return Container(
        width: _isSidebarCollapsed ? 70 : 250,
        decoration: BoxDecoration(
          color: isDark ? AppConstants.cardColorDark : Colors.white,
          border: Border(right: BorderSide(color: isDark ? Colors.grey[800]! : Colors.grey[200]!)),
        ),
        child: Column(
          children: [
            // Sidebar Header / Logo
            Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              child: Row(
                mainAxisAlignment: _isSidebarCollapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
                children: [
                  const Icon(Icons.local_hospital, color: AppConstants.primaryColor, size: 28),
                  if (!_isSidebarCollapsed) ...[
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Admin Panel',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ]
                ],
              ),
            ),
            
            // Add Developer Sandbox Controls here for Mobile!
            if (!isDesktop) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  children: [
                    if (_isSeeding)
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.purple),
                      )
                    else
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(context); // Close Drawer
                            _seedDemoData();
                          },
                          icon: const Icon(Icons.cloud_sync, size: 16),
                          label: const Text('Seed Sandbox Data', style: TextStyle(fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.purple,
                            side: const BorderSide(color: Colors.purple),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.purple.withOpacity(0.5)),
                        color: Colors.purple.withOpacity(0.05),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _actingRole,
                          isExpanded: true,
                          items: const [
                            DropdownMenuItem(value: 'super_admin', child: Text('Super Admin', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                            DropdownMenuItem(value: 'moderator', child: Text('Moderator', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                            DropdownMenuItem(value: 'finance_admin', child: Text('Finance Admin', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                          ],
                          onChanged: (val) {
                            setState(() {
                              _actingRole = val!;
                              final newItems = _getNavItems();
                              final exists = newItems.any((item) => item['title'] == _currentTab);
                              if (!exists && newItems.isNotEmpty) {
                                _currentTab = newItems.first['title'];
                              }
                            });
                            Navigator.pop(context); // Close Drawer
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(),
            ],
            
            // Collapser Toggle button
            if (isDesktop)
              Align(
                alignment: _isSidebarCollapsed ? Alignment.center : Alignment.centerRight,
                child: IconButton(
                  icon: Icon(_isSidebarCollapsed ? Icons.chevron_right : Icons.chevron_left),
                  onPressed: () => setState(() => _isSidebarCollapsed = !_isSidebarCollapsed),
                ),
              ),
            const Divider(),
            
            // Navigation Items List
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: navItems.length,
                itemBuilder: (context, index) {
                  final item = navItems[index];
                  final isSelected = _currentTab == item['title'];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        setState(() => _currentTab = item['title']);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: isSelected 
                              ? AppConstants.primaryColor.withOpacity(0.15) 
                              : Colors.transparent,
                        ),
                        child: Row(
                          mainAxisAlignment: _isSidebarCollapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
                          children: [
                            Icon(
                              item['icon'] as IconData,
                              color: isSelected ? AppConstants.primaryColor : Colors.grey[500],
                              size: 20,
                            ),
                            if (!_isSidebarCollapsed) ...[
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  item['title'] as String,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    color: isSelected ? AppConstants.primaryColor : (isDark ? Colors.white70 : Colors.black87),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ]
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            
            // Logged in admin profile display
            const Divider(),
            Container(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: _isSidebarCollapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.purple.withOpacity(0.2),
                    child: const Icon(Icons.person, color: Colors.purple),
                  ),
                  if (!_isSidebarCollapsed) ...[
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Sys Admin', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          Text('admin@sehat.com', style: TextStyle(color: Colors.grey, fontSize: 11), overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    )
                  ]
                ],
              ),
            )
          ],
        ),
      );
    }

    return Scaffold(
      drawer: !isDesktop 
          ? Drawer(
              child: SafeArea(
                child: sidebarContent(),
              ),
            ) 
          : null,
      body: Row(
        children: [
          if (isDesktop) sidebarContent(),
          Expanded(
            child: Container(
              color: isDark ? AppConstants.backgroundColorDark : AppConstants.backgroundColorLight,
              child: Column(
                children: [
                  header,
                  Expanded(
                    child: contentBody,
                  ),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}

// --------------------------------------------------------------------------------
// 1. Dashboard Overview View (Interactive charts and key numbers)
// --------------------------------------------------------------------------------
class DashboardOverviewView extends ConsumerWidget {
  const DashboardOverviewView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final patientsAsync = ref.watch(adminPatientsProvider);
    final doctorsAsync = ref.watch(adminDoctorsProvider);
    final apptsAsync = ref.watch(adminAppointmentsProvider);

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return patientsAsync.when(
      data: (patients) {
        return doctorsAsync.when(
          data: (doctors) {
            return apptsAsync.when(
              data: (appts) {
                // Calculate metrics
                final totalPatients = patients.length;
                final totalDoctors = doctors.length;
                final pendingApprovals = doctors.where((d) => d.status == 'pending').length;
                final totalAppointments = appts.length;
                
                double totalRevenue = 0;
                double docPayouts = 0;
                for (var appt in appts) {
                  if (appt.status == 'completed' || appt.status == 'paid') {
                    // Let's assume standard consultation fees average
                    final doc = doctors.firstWhere((d) => d.doctorId == appt.doctorId, 
                        orElse: () => DoctorModel(doctorId: '', name: '', specialty: '', qualification: '', experienceYears: 0, consultationFee: 1000, rating: 0, totalReviews: 0, availableSlots: [], gender: '', profilePic: ''));
                    totalRevenue += doc.consultationFee;
                    docPayouts += doc.consultationFee * 0.8; // Net 80% to doctor
                  }
                }
                
                final platformEarnings = totalRevenue * 0.2; // 20% platform commission

                // Specialty Distribution count
                final specialtyCount = <String, int>{};
                for (var appt in appts) {
                  specialtyCount[appt.doctorSpecialty] = (specialtyCount[appt.doctorSpecialty] ?? 0) + 1;
                }
                final topSpecialties = specialtyCount.entries.toList()
                  ..sort((a, b) => b.value.compareTo(a.value));

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Welcome to control room. Here are key performance indices.',
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 20),
                      
                      // KPI Row Grid
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isNarrow = constraints.maxWidth < 600;
                          final crossCount = constraints.maxWidth > 1200 ? 5 : (constraints.maxWidth > 800 ? 3 : 2);
                          final aspect = isNarrow ? 1.35 : 2.2;
                          return GridView(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossCount,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: aspect,
                            ),
                            children: [
                              _buildKpiCard('Total Patients', totalPatients.toString(), Icons.people, Colors.teal, '+12% this month', isDark, isNarrow: isNarrow),
                              _buildKpiCard('Total Doctors', totalDoctors.toString(), Icons.medical_services, Colors.orange, '+$pendingApprovals pending', isDark, isNarrow: isNarrow),
                              _buildKpiCard('Gross Revenue', 'Rs. ${totalRevenue.toStringAsFixed(0)}', Icons.payment, Colors.green, 'All time billing', isDark, isNarrow: isNarrow),
                              _buildKpiCard('Platform Cut', 'Rs. ${platformEarnings.toStringAsFixed(0)}', Icons.account_balance, Colors.purple, '20% Comm.', isDark, isNarrow: isNarrow),
                              _buildKpiCard('Consultations', totalAppointments.toString(), Icons.video_call, Colors.blue, 'Appt booking logs', isDark, isNarrow: isNarrow),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                      
                      // Charts Row / Column based on responsiveness
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth > 900;
                          
                          final chartCard = Card(
                            elevation: 2,
                            color: isDark ? AppConstants.cardColorDark : Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Gross Revenue Overview', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 20),
                                  // Custom Drawn premium chart using Flutter containers
                                  SizedBox(
                                    height: 200,
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        _buildChartBar('Mon', 25, 'Rs.15k', isDark),
                                        _buildChartBar('Tue', 45, 'Rs.27k', isDark),
                                        _buildChartBar('Wed', 30, 'Rs.18k', isDark),
                                        _buildChartBar('Thu', 60, 'Rs.36k', isDark),
                                        _buildChartBar('Fri', 80, 'Rs.48k', isDark),
                                        _buildChartBar('Sat', 95, 'Rs.57k', isDark),
                                        _buildChartBar('Sun', 50, 'Rs.30k', isDark),
                                      ],
                                    ),
                                  )
                                ],
                              ),
                            ),
                          );

                          final specialtyCard = Card(
                            elevation: 2,
                            color: isDark ? AppConstants.cardColorDark : Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Popular Specialties', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 20),
                                  if (topSpecialties.isEmpty)
                                    const Center(child: Padding(
                                      padding: EdgeInsets.symmetric(vertical: 40.0),
                                      child: Text('No appointments booked yet.'),
                                    ))
                                  else
                                    ListView.builder(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      itemCount: topSpecialties.length > 4 ? 4 : topSpecialties.length,
                                      itemBuilder: (context, idx) {
                                        final entry = topSpecialties[idx];
                                        final pct = entry.value / totalAppointments;
                                        return Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 8.0),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                children: [
                                                  Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w500)),
                                                  Text('${(pct * 100).toStringAsFixed(0)}% (${entry.value})'),
                                                ],
                                              ),
                                              const SizedBox(height: 6),
                                              ClipRRect(
                                                borderRadius: BorderRadius.circular(4),
                                                child: LinearProgressIndicator(
                                                  value: pct,
                                                  backgroundColor: isDark ? Colors.grey[800] : Colors.grey[200],
                                                  color: AppConstants.primaryColor,
                                                  minHeight: 8,
                                                ),
                                              )
                                            ],
                                          ),
                                        );
                                      },
                                    )
                                ],
                              ),
                            ),
                          );

                          if (isWide) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 3, child: chartCard),
                                const SizedBox(width: 20),
                                Expanded(flex: 2, child: specialtyCard),
                              ],
                            );
                          } else {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                chartCard,
                                const SizedBox(height: 20),
                                specialtyCard,
                              ],
                            );
                          }
                        },
                      ),
                      
                      const SizedBox(height: 24),
                      // Active consultations card
                      Card(
                        elevation: 2,
                        color: isDark ? AppConstants.cardColorDark : Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            children: [
                              // Pulsating circle
                              Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: Colors.green.withOpacity(0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: const BoxDecoration(
                                      color: Colors.green,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                'Real-time Activity Simulator: ',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const Text(
                                '3 active video consultations ongoing. Live server status is healthy.',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      )
                    ],
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error loading appointments: $err')),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Error loading doctors: $err')),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error loading patients: $err')),
    );
  }

  Widget _buildKpiCard(String title, String val, IconData icon, Color col, String subtitle, bool isDark, {bool isNarrow = false}) {
    if (isNarrow) {
      return Card(
        elevation: 2,
        color: isDark ? AppConstants.cardColorDark : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: col.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: col, size: 16),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(title, style: const TextStyle(fontSize: 11, color: Colors.grey), overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(val, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(fontSize: 9, color: col, fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      );
    }

    return Card(
      elevation: 2,
      color: isDark ? AppConstants.cardColorDark : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: col.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: col, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey), overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(val, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: 10, color: col, fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildChartBar(String day, int valPercent, String amtLabel, bool isDark) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(amtLabel, style: const TextStyle(fontSize: 10, color: Colors.grey)),
        const SizedBox(height: 6),
        Container(
          width: 32,
          height: (valPercent / 100) * 130,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppConstants.primaryColor, Colors.greenAccent],
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
            ),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(height: 8),
        Text(day, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
      ],
    );
  }
}

// --------------------------------------------------------------------------------
// 2. Doctor Approval Queue View
// --------------------------------------------------------------------------------
class DoctorApprovalsView extends ConsumerWidget {
  const DoctorApprovalsView({super.key});

  void _showApprovalDialog(BuildContext context, WidgetRef ref, DoctorModel doctor) {
    showDialog(
      context: context,
      builder: (context) {
        final rejectReasonCtrl = TextEditingController();
        return AlertDialog(
          title: Text('Verify ${doctor.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Specialty: ${doctor.specialty}'),
              Text('Qualifications: ${doctor.qualification}'),
              Text('Experience: ${doctor.experienceYears} Years'),
              const SizedBox(height: 16),
              const Text('Degree & Medical License verification status:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Container(
                width: double.maxFinite,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: Colors.grey.withOpacity(0.1),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.attachment, color: Colors.purple),
                    SizedBox(width: 8),
                    Expanded(child: Text('pmc_license_cert_doc_signed.pdf (1.8 MB)', overflow: TextOverflow.ellipsis)),
                    Icon(Icons.verified, color: Colors.green),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: rejectReasonCtrl,
                decoration: const InputDecoration(
                  labelText: 'Rejection Reason (only required if rejecting)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
              onPressed: () async {
                final reason = rejectReasonCtrl.text.trim();
                if (reason.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter rejection feedback reason first.')),
                  );
                  return;
                }
                final firestore = ref.read(firestoreServiceProvider);
                final updated = doctor.copyWith(status: 'blocked', isVerified: false);
                await firestore.updateDoctorProfileAdmin(updated);
                ref.invalidate(adminDoctorsProvider);
                
                // Log notification
                await firestore.saveNotificationLog(NotificationLogModel(
                  notificationId: 'notif_${DateTime.now().millisecondsSinceEpoch}',
                  title: 'Profile Verification Rejected',
                  body: 'Your medical verification request was rejected: $reason',
                  targetAudience: 'specific_user',
                  targetUserId: doctor.doctorId,
                  sentAt: DateTime.now(),
                  sentBy: 'sys_admin',
                ));

                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Doctor profile status updated to Rejected/Blocked.')),
                );
              },
              child: const Text('Reject'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
              onPressed: () async {
                final firestore = ref.read(firestoreServiceProvider);
                final updated = doctor.copyWith(status: 'active', isVerified: true);
                await firestore.updateDoctorProfileAdmin(updated);
                ref.invalidate(adminDoctorsProvider);
                
                // Log notification
                await firestore.saveNotificationLog(NotificationLogModel(
                  notificationId: 'notif_${DateTime.now().millisecondsSinceEpoch}',
                  title: 'Account Verified!',
                  body: 'Congratulations! Your profile has been verified by admin. You can now accept appointment slots.',
                  targetAudience: 'specific_user',
                  targetUserId: doctor.doctorId,
                  sentAt: DateTime.now(),
                  sentBy: 'sys_admin',
                ));

                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Doctor verified and activated!')),
                );
              },
              child: const Text('Approve'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final doctorsAsync = ref.watch(adminDoctorsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return doctorsAsync.when(
      data: (doctors) {
        final pending = doctors.where((d) => d.status == 'pending').toList();
        
        if (pending.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle_outline, size: 60, color: Colors.green),
                SizedBox(height: 16),
                Text('No doctors in registration queue.', style: TextStyle(fontSize: 16, color: Colors.grey)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: pending.length,
          itemBuilder: (context, index) {
            final doc = pending[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              color: isDark ? AppConstants.cardColorDark : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth > 550) {
                      return Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundImage: NetworkImage(doc.profilePic),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(doc.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 4),
                                Text('${doc.specialty} | ${doc.qualification}', style: const TextStyle(color: Colors.grey)),
                                const SizedBox(height: 4),
                                Text('${doc.experienceYears} Years Experience', style: const TextStyle(fontSize: 12)),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppConstants.primaryColor,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => _showApprovalDialog(context, ref, doc),
                            child: const Text('Inspect Profile'),
                          ),
                        ],
                      );
                    } else {
                      return Column(
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 25,
                                backgroundImage: NetworkImage(doc.profilePic),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(doc.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 4),
                                    Text('${doc.specialty} | ${doc.qualification}', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                                    const SizedBox(height: 4),
                                    Text('${doc.experienceYears} Years Experience', style: const TextStyle(fontSize: 11)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppConstants.primaryColor,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => _showApprovalDialog(context, ref, doc),
                              child: const Text('Inspect Profile'),
                            ),
                          ),
                        ],
                      );
                    }
                  },
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error loading approvals: $err')),
    );
  }
}

// --------------------------------------------------------------------------------
// 3. Doctors List Management View
// --------------------------------------------------------------------------------
class DoctorsListView extends ConsumerStatefulWidget {
  const DoctorsListView({super.key});

  @override
  ConsumerState<DoctorsListView> createState() => _DoctorsListViewState();
}

class _DoctorsListViewState extends ConsumerState<DoctorsListView> {
  String _search = '';
  String _specialtyFilter = 'All';
  String _statusFilter = 'All';

  void _showEditDoctorDialog(DoctorModel doc) {
    final nameCtrl = TextEditingController(text: doc.name);
    final feeCtrl = TextEditingController(text: doc.consultationFee.toString());
    final qualCtrl = TextEditingController(text: doc.qualification);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Edit ${doc.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              TextField(
                controller: qualCtrl,
                decoration: const InputDecoration(labelText: 'Qualification'),
              ),
              TextField(
                controller: feeCtrl,
                decoration: const InputDecoration(labelText: 'Consultation Fee (Rs.)'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final firestore = ref.read(firestoreServiceProvider);
                final updated = doc.copyWith(
                  name: nameCtrl.text.trim(),
                  qualification: qualCtrl.text.trim(),
                  consultationFee: double.tryParse(feeCtrl.text) ?? doc.consultationFee,
                );
                await firestore.updateDoctorProfileAdmin(updated);
                ref.invalidate(adminDoctorsProvider);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Doctor profile updated successfully!')),
                );
              },
              child: const Text('Save'),
            )
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final doctorsAsync = ref.watch(adminDoctorsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return doctorsAsync.when(
      data: (doctors) {
        // Filter doctor list
        final filtered = doctors.where((d) {
          final matchesSearch = d.name.toLowerCase().contains(_search.toLowerCase()) || 
                                d.specialty.toLowerCase().contains(_search.toLowerCase());
          final matchesSpecialty = _specialtyFilter == 'All' || d.specialty == _specialtyFilter;
          final matchesStatus = _statusFilter == 'All' || 
                                (_statusFilter == 'Active' && d.status == 'active') || 
                                (_statusFilter == 'Suspended' && d.status == 'suspended') ||
                                (_statusFilter == 'Blocked' && d.status == 'blocked');
          return matchesSearch && matchesSpecialty && matchesStatus;
        }).toList();

        return Column(
          children: [
            // Search / Filter row
            Padding(
              padding: const EdgeInsets.all(16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth > 750) {
                    return Row(
                      children: [
                        Expanded(
                          child: TextField(
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.search),
                              hintText: 'Search doctor by name or specialty...',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (val) => setState(() => _search = val),
                          ),
                        ),
                        const SizedBox(width: 16),
                        DropdownButton<String>(
                          value: _specialtyFilter,
                          items: ['All', ...AppConstants.specialties].map((spec) {
                            return DropdownMenuItem(value: spec, child: Text(spec));
                          }).toList(),
                          onChanged: (val) => setState(() => _specialtyFilter = val!),
                        ),
                        const SizedBox(width: 16),
                        DropdownButton<String>(
                          value: _statusFilter,
                          items: const [
                            DropdownMenuItem(value: 'All', child: Text('All Statuses')),
                            DropdownMenuItem(value: 'Active', child: Text('Active Only')),
                            DropdownMenuItem(value: 'Suspended', child: Text('Suspended')),
                            DropdownMenuItem(value: 'Blocked', child: Text('Blocked')),
                          ],
                          onChanged: (val) => setState(() => _statusFilter = val!),
                        ),
                      ],
                    );
                  } else {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.search),
                            hintText: 'Search doctor by name or specialty...',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (val) => setState(() => _search = val),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _specialtyFilter,
                                    isExpanded: true,
                                    items: ['All', ...AppConstants.specialties].map((spec) {
                                      return DropdownMenuItem(value: spec, child: Text(spec));
                                    }).toList(),
                                    onChanged: (val) => setState(() => _specialtyFilter = val!),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _statusFilter,
                                    isExpanded: true,
                                    items: const [
                                      DropdownMenuItem(value: 'All', child: Text('All Statuses')),
                                      DropdownMenuItem(value: 'Active', child: Text('Active Only')),
                                      DropdownMenuItem(value: 'Suspended', child: Text('Suspended')),
                                      DropdownMenuItem(value: 'Blocked', child: Text('Blocked')),
                                    ],
                                    onChanged: (val) => setState(() => _statusFilter = val!),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  }
                },
              ),
            ),
            
            // Ledger table
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.vertical,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Doctor')),
                      DataColumn(label: Text('Specialty')),
                      DataColumn(label: Text('Fee')),
                      DataColumn(label: Text('Rating')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Actions')),
                    ],
                    rows: filtered.map((d) {
                      Color statusCol = Colors.green;
                      if (d.status == 'suspended') statusCol = Colors.orange;
                      if (d.status == 'blocked') statusCol = Colors.red;

                      return DataRow(
                        cells: [
                          DataCell(Row(
                            children: [
                              CircleAvatar(
                                radius: 15,
                                backgroundImage: NetworkImage(d.profilePic),
                              ),
                              const SizedBox(width: 8),
                              Text(d.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          )),
                          DataCell(Text(d.specialty)),
                          DataCell(Text('Rs. ${d.consultationFee}')),
                          DataCell(Row(
                            children: [
                              const Icon(Icons.star, color: Colors.amber, size: 16),
                              const SizedBox(width: 4),
                              Text('${d.rating} (${d.totalReviews})'),
                            ],
                          )),
                          DataCell(Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: statusCol.withOpacity(0.1),
                            ),
                            child: Text(d.status.toUpperCase(), style: TextStyle(color: statusCol, fontWeight: FontWeight.bold, fontSize: 11)),
                          )),
                          DataCell(Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, color: Colors.blue),
                                onPressed: () => _showEditDoctorDialog(d),
                              ),
                              IconButton(
                                icon: Icon(d.status == 'active' ? Icons.block : Icons.check_circle_outline, color: Colors.orange),
                                tooltip: d.status == 'active' ? 'Suspend/Block' : 'Activate',
                                onPressed: () async {
                                  final firestore = ref.read(firestoreServiceProvider);
                                  final newStatus = d.status == 'active' ? 'suspended' : 'active';
                                  final updated = d.copyWith(status: newStatus);
                                  await firestore.updateDoctorProfileAdmin(updated);
                                  ref.invalidate(adminDoctorsProvider);
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () async {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: const Text('Delete Doctor'),
                                      content: Text('Are you sure you want to permanently delete ${d.name}?'),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                                      ],
                                    ),
                                  );
                                  if (confirm == true) {
                                    final firestore = ref.read(firestoreServiceProvider);
                                    await firestore.deleteUserAccount(d.doctorId);
                                    ref.invalidate(adminDoctorsProvider);
                                  }
                                },
                              ),
                            ],
                          )),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error loading doctor list: $err')),
    );
  }
}

// --------------------------------------------------------------------------------
// 4. Patient Registry View
// --------------------------------------------------------------------------------
class PatientRegistryView extends ConsumerStatefulWidget {
  const PatientRegistryView({super.key});

  @override
  ConsumerState<PatientRegistryView> createState() => _PatientRegistryViewState();
}

class _PatientRegistryViewState extends ConsumerState<PatientRegistryView> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final patientsAsync = ref.watch(adminPatientsProvider);
    final apptsAsync = ref.watch(adminAppointmentsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return patientsAsync.when(
      data: (patients) {
        return apptsAsync.when(
          data: (appts) {
            final filtered = patients.where((p) {
              return p.name.toLowerCase().contains(_search.toLowerCase()) || 
                     p.email.toLowerCase().contains(_search.toLowerCase()) ||
                     p.phone.contains(_search);
            }).toList();

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search patient by name, email or phone...',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (val) => setState(() => _search = val),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.vertical,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Patient')),
                          DataColumn(label: Text('Phone')),
                          DataColumn(label: Text('City')),
                          DataColumn(label: Text('Total Spend')),
                          DataColumn(label: Text('Status')),
                          DataColumn(label: Text('Actions')),
                        ],
                        rows: filtered.map((p) {
                          // Calculate total spend
                          final patientAppts = appts.where((a) => a.patientId == p.uid && a.paymentStatus == 'paid');
                          final totalSpend = patientAppts.length * 1000.0; // Simulated average
                          
                          Color statusCol = p.status == 'active' ? Colors.green : Colors.red;

                          return DataRow(
                            cells: [
                              DataCell(Row(
                                children: [
                                  CircleAvatar(
                                    radius: 15,
                                    backgroundImage: NetworkImage(p.profilePic.isNotEmpty ? p.profilePic : 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=100'),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                ],
                              )),
                              DataCell(Text(p.phone)),
                              DataCell(Text(p.city)),
                              DataCell(Text('Rs. ${totalSpend.toStringAsFixed(0)}')),
                              DataCell(Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(4),
                                  color: statusCol.withOpacity(0.1),
                                ),
                                child: Text(p.status.toUpperCase(), style: TextStyle(color: statusCol, fontWeight: FontWeight.bold, fontSize: 11)),
                              )),
                              DataCell(Row(
                                children: [
                                  IconButton(
                                    icon: Icon(p.status == 'active' ? Icons.lock : Icons.lock_open, color: Colors.orange),
                                    tooltip: p.status == 'active' ? 'Block Patient' : 'Unblock Patient',
                                    onPressed: () async {
                                      final firestore = ref.read(firestoreServiceProvider);
                                      final newStatus = p.status == 'active' ? 'blocked' : 'active';
                                      await firestore.blockUnblockUser(p.uid, newStatus);
                                      ref.invalidate(adminPatientsProvider);
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: () async {
                                      final confirm = await showDialog<bool>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: const Text('Delete Patient Account'),
                                          content: Text('Are you sure you want to permanently delete patient profile ${p.name}?'),
                                          actions: [
                                            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                                          ],
                                        ),
                                      );
                                      if (confirm == true) {
                                        final firestore = ref.read(firestoreServiceProvider);
                                        await firestore.deleteUserAccount(p.uid);
                                        ref.invalidate(adminPatientsProvider);
                                      }
                                    },
                                  )
                                ],
                              ))
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Error loading appointments: $err')),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error loading patients: $err')),
    );
  }
}

// --------------------------------------------------------------------------------
// 5. Appointments Platform Tracker View
// --------------------------------------------------------------------------------
class AppointmentsLogView extends ConsumerStatefulWidget {
  const AppointmentsLogView({super.key});

  @override
  ConsumerState<AppointmentsLogView> createState() => _AppointmentsLogViewState();
}

class _AppointmentsLogViewState extends ConsumerState<AppointmentsLogView> {
  String _search = '';
  String _statusFilter = 'All';

  void _showApptDetails(AppointmentModel appt) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Appointment #${appt.appointmentId}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Patient: ${appt.patientName} (${appt.patientId})'),
              Text('Doctor: ${appt.doctorName} (${appt.doctorSpecialty})'),
              Text('Date/Time: ${appt.dateTime.toLocal().toString().substring(0, 16)}'),
              Text('Status: ${appt.status.toUpperCase()}'),
              Text('Payment ID: ${appt.paymentId.isEmpty ? 'N/A' : appt.paymentId}'),
              Text('Payment status: ${appt.paymentStatus.toUpperCase()}'),
              Text('Visit Reason: ${appt.reasonForVisit}'),
            ],
          ),
          actions: [
            if (appt.status == 'paid')
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
                onPressed: () async {
                  final firestore = ref.read(firestoreServiceProvider);
                  await firestore.cancelAppointment(appt.appointmentId, refund: true);
                  ref.invalidate(adminAppointmentsProvider);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Appointment cancelled and marked refunded.')),
                  );
                },
                child: const Text('Cancel & Refund'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            )
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final apptsAsync = ref.watch(adminAppointmentsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return apptsAsync.when(
      data: (appts) {
        final filtered = appts.where((a) {
          final matchesSearch = a.patientName.toLowerCase().contains(_search.toLowerCase()) || 
                                a.doctorName.toLowerCase().contains(_search.toLowerCase());
          final matchesStatus = _statusFilter == 'All' || a.status == _statusFilter.toLowerCase();
          return matchesSearch && matchesStatus;
        }).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth > 750) {
                    return Row(
                      children: [
                        Expanded(
                          child: TextField(
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.search),
                              hintText: 'Search appt by doctor or patient name...',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (val) => setState(() => _search = val),
                          ),
                        ),
                        const SizedBox(width: 16),
                        DropdownButton<String>(
                          value: _statusFilter,
                          items: const [
                            DropdownMenuItem(value: 'All', child: Text('All Statuses')),
                            DropdownMenuItem(value: 'Paid', child: Text('Paid')),
                            DropdownMenuItem(value: 'Completed', child: Text('Completed')),
                            DropdownMenuItem(value: 'Cancelled', child: Text('Cancelled')),
                          ],
                          onChanged: (val) => setState(() => _statusFilter = val!),
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton.icon(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('CSV Report downloaded successfully to local Downloads! (Simulation)')),
                            );
                          },
                          icon: const Icon(Icons.file_download),
                          label: const Text('CSV Export'),
                        ),
                      ],
                    );
                  } else {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.search),
                            hintText: 'Search appt by doctor or patient name...',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (val) => setState(() => _search = val),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _statusFilter,
                                    isExpanded: true,
                                    items: const [
                                      DropdownMenuItem(value: 'All', child: Text('All Statuses')),
                                      DropdownMenuItem(value: 'Paid', child: Text('Paid')),
                                      DropdownMenuItem(value: 'Completed', child: Text('Completed')),
                                      DropdownMenuItem(value: 'Cancelled', child: Text('Cancelled')),
                                    ],
                                    onChanged: (val) => setState(() => _statusFilter = val!),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton.icon(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('CSV Report downloaded successfully to local Downloads! (Simulation)')),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                              ),
                              icon: const Icon(Icons.file_download, size: 18),
                              label: const Text('CSV Export', style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                      ],
                    );
                  }
                },
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.vertical,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Appointment ID')),
                      DataColumn(label: Text('Patient')),
                      DataColumn(label: Text('Doctor')),
                      DataColumn(label: Text('Date & Time')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Payment')),
                      DataColumn(label: Text('Action')),
                    ],
                    rows: filtered.map((a) {
                      Color statusCol = Colors.green;
                      if (a.status == 'cancelled') statusCol = Colors.red;
                      if (a.status == 'pending_payment') statusCol = Colors.orange;

                      return DataRow(
                        cells: [
                          DataCell(Text(a.appointmentId)),
                          DataCell(Text(a.patientName)),
                          DataCell(Text(a.doctorName)),
                          DataCell(Text(a.dateTime.toLocal().toString().substring(0, 16))),
                          DataCell(Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: statusCol.withOpacity(0.1),
                            ),
                            child: Text(a.status.toUpperCase(), style: TextStyle(color: statusCol, fontWeight: FontWeight.bold, fontSize: 11)),
                          )),
                          DataCell(Text(a.paymentStatus.toUpperCase(), style: TextStyle(color: a.paymentStatus == 'paid' ? Colors.green : Colors.orange))),
                          DataCell(TextButton(
                            child: const Text('Inspect'),
                            onPressed: () => _showApptDetails(a),
                          )),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            )
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error loading appointments: $err')),
    );
  }
}

// --------------------------------------------------------------------------------
// 6. Payouts & Earnings View
// --------------------------------------------------------------------------------
class PayoutsEarningsView extends ConsumerStatefulWidget {
  final String actingRole;
  const PayoutsEarningsView({super.key, required this.actingRole});

  @override
  ConsumerState<PayoutsEarningsView> createState() => _PayoutsEarningsViewState();
}

class _PayoutsEarningsViewState extends ConsumerState<PayoutsEarningsView> {
  final List<String> _selectedPayouts = [];

  void _showProcessPayoutDialog(PayoutModel payout) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Process Doctor Payout'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Doctor: ${payout.doctorName}'),
              Text('Amount: Rs. ${payout.amount}'),
              Text('Payout Channel: ${payout.paymentMethod.toUpperCase()}'),
              const SizedBox(height: 10),
              const Text('Account Info:', style: TextStyle(fontWeight: FontWeight.bold)),
              Container(
                width: double.maxFinite,
                padding: const EdgeInsets.all(10),
                color: Colors.grey.withOpacity(0.1),
                child: Text(jsonEncode(payout.accountDetails)),
              )
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
              onPressed: () async {
                final firestore = ref.read(firestoreServiceProvider);
                final updated = payout.copyWith(
                  status: 'processed',
                  processedAt: DateTime.now(),
                  processedBy: 'admin_uid',
                );
                await firestore.savePayout(updated);
                ref.invalidate(adminPayoutsProvider);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Payout marked as processed successfully!')),
                );
              },
              child: const Text('Mark Paid'),
            )
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final payoutsAsync = ref.watch(adminPayoutsProvider);
    final isFinanceOrSuper = widget.actingRole == 'super_admin' || widget.actingRole == 'finance_admin';

    if (!isFinanceOrSuper) {
      return const Center(child: Text('Access Denied. Finance clearance required.'));
    }

    return payoutsAsync.when(
      data: (payouts) {
        if (payouts.isEmpty) {
          return const Center(child: Text('No payouts logged. Seed sandbox data first.'));
        }

        return Column(
          children: [
            // Bulk control bar
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  ElevatedButton(
                    onPressed: _selectedPayouts.isEmpty ? null : () async {
                      final firestore = ref.read(firestoreServiceProvider);
                      for (var id in _selectedPayouts) {
                        final original = payouts.firstWhere((p) => p.payoutId == id);
                        final updated = original.copyWith(
                          status: 'processed',
                          processedAt: DateTime.now(),
                          processedBy: 'admin_uid',
                        );
                        await firestore.savePayout(updated);
                      }
                      setState(() => _selectedPayouts.clear());
                      ref.invalidate(adminPayoutsProvider);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Bulk payouts processed successfully!')),
                      );
                    },
                    child: Text('Bulk Process (${_selectedPayouts.length} Selected)'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.vertical,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Select')),
                      DataColumn(label: Text('Payout ID')),
                      DataColumn(label: Text('Doctor')),
                      DataColumn(label: Text('Amount')),
                      DataColumn(label: Text('Channel')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Action')),
                    ],
                    rows: payouts.map((p) {
                      final isSelected = _selectedPayouts.contains(p.payoutId);
                      final isPending = p.status == 'pending';

                      return DataRow(
                        selected: isSelected,
                        cells: [
                          DataCell(
                            Checkbox(
                              value: isSelected,
                              onChanged: isPending ? (val) {
                                setState(() {
                                  if (val == true) {
                                    _selectedPayouts.add(p.payoutId);
                                  } else {
                                    _selectedPayouts.remove(p.payoutId);
                                  }
                                });
                              } : null,
                            ),
                          ),
                          DataCell(Text(p.payoutId)),
                          DataCell(Text(p.doctorName)),
                          DataCell(Text('Rs. ${p.amount}')),
                          DataCell(Text(p.paymentMethod.toUpperCase())),
                          DataCell(Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: p.status == 'processed' ? Colors.green.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
                            ),
                            child: Text(p.status.toUpperCase(), style: TextStyle(color: p.status == 'processed' ? Colors.green : Colors.orange, fontWeight: FontWeight.bold, fontSize: 11)),
                          )),
                          DataCell(
                            isPending ? ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5)),
                              child: const Text('Process'),
                              onPressed: () => _showProcessPayoutDialog(p),
                            ) : Text('Paid on ${p.processedAt?.toString().substring(0,10)}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            )
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error loading payouts: $err')),
    );
  }
}

// --------------------------------------------------------------------------------
// 7. Content Management View (Tabs for Specialty, City, FAQ, Promos)
// --------------------------------------------------------------------------------
class ContentManagementView extends ConsumerStatefulWidget {
  const ContentManagementView({super.key});

  @override
  ConsumerState<ContentManagementView> createState() => _ContentManagementViewState();
}

class _ContentManagementViewState extends ConsumerState<ContentManagementView> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      children: [
        TabBar(
          controller: _tabController,
          labelColor: AppConstants.primaryColor,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppConstants.primaryColor,
          tabs: const [
            Tab(text: 'Specialties', icon: Icon(Icons.healing)),
            Tab(text: 'Cities', icon: Icon(Icons.location_city)),
            Tab(text: 'FAQs', icon: Icon(Icons.help)),
            Tab(text: 'Promo Codes', icon: Icon(Icons.percent)),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildSpecialtiesTab(),
              _buildCitiesTab(),
              _buildFAQsTab(),
              _buildPromosTab(),
            ],
          ),
        ),
      ],
    );
  }

  // Specialties Sub-Tab
  Widget _buildSpecialtiesTab() {
    final specialtiesAsync = ref.watch(adminSpecialtiesProvider);
    final nameCtrl = TextEditingController();
    final orderCtrl = TextEditingController();

    return specialtiesAsync.when(
      data: (list) {
        return Scaffold(
          floatingActionButton: FloatingActionButton(
            mini: true,
            backgroundColor: AppConstants.primaryColor,
            foregroundColor: Colors.white,
            child: const Icon(Icons.add),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Add Specialty'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Specialty Name')),
                      TextField(controller: orderCtrl, decoration: const InputDecoration(labelText: 'Display Order'), keyboardType: TextInputType.number),
                    ],
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                    ElevatedButton(
                      onPressed: () async {
                        final firestore = ref.read(firestoreServiceProvider);
                        final name = nameCtrl.text.trim();
                        final order = int.tryParse(orderCtrl.text) ?? 1;
                        if (name.isNotEmpty) {
                          await firestore.saveSpecialty(name, {'display_order': order, 'fee_min': 1000, 'fee_max': 3000});
                          ref.invalidate(adminSpecialtiesProvider);
                          Navigator.pop(context);
                        }
                      },
                      child: const Text('Add'),
                    )
                  ],
                ),
              );
            },
          ),
          body: list.isEmpty
              ? const Center(child: Text('No specialties added. Seed demo data first.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final spec = list[index];
                    return Card(
                      child: ListTile(
                        title: Text(spec['id'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('Order priority: ${spec['display_order']}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () async {
                            final firestore = ref.read(firestoreServiceProvider);
                            await firestore.deleteSpecialty(spec['id']);
                            ref.invalidate(adminSpecialtiesProvider);
                          },
                        ),
                      ),
                    );
                  },
                ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error: $err')),
    );
  }

  // Cities Sub-Tab
  Widget _buildCitiesTab() {
    final citiesAsync = ref.watch(adminCitiesProvider);
    final cityCtrl = TextEditingController();

    return citiesAsync.when(
      data: (list) {
        return Scaffold(
          floatingActionButton: FloatingActionButton(
            mini: true,
            backgroundColor: AppConstants.primaryColor,
            foregroundColor: Colors.white,
            child: const Icon(Icons.add),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Add Available City'),
                  content: TextField(controller: cityCtrl, decoration: const InputDecoration(labelText: 'City Name')),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                    ElevatedButton(
                      onPressed: () async {
                        final firestore = ref.read(firestoreServiceProvider);
                        final name = cityCtrl.text.trim();
                        if (name.isNotEmpty) {
                          await firestore.saveCity(name, {'is_active': true});
                          ref.invalidate(adminCitiesProvider);
                          Navigator.pop(context);
                        }
                      },
                      child: const Text('Add'),
                    )
                  ],
                ),
              );
            },
          ),
          body: list.isEmpty
              ? const Center(child: Text('No cities added. Seed demo data.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final city = list[index];
                    final isActive = city['is_active'] ?? true;
                    return Card(
                      child: SwitchListTile(
                        value: isActive,
                        title: Text(city['id'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(isActive ? 'Active' : 'Inactive'),
                        onChanged: (val) async {
                          final firestore = ref.read(firestoreServiceProvider);
                          await firestore.saveCity(city['id'], {'is_active': val});
                          ref.invalidate(adminCitiesProvider);
                        },
                      ),
                    );
                  },
                ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error: $err')),
    );
  }

  // FAQs Sub-Tab
  Widget _buildFAQsTab() {
    final faqsAsync = ref.watch(adminFAQsProvider);
    final questionCtrl = TextEditingController();
    final answerCtrl = TextEditingController();

    return faqsAsync.when(
      data: (list) {
        return Scaffold(
          floatingActionButton: FloatingActionButton(
            mini: true,
            backgroundColor: AppConstants.primaryColor,
            foregroundColor: Colors.white,
            child: const Icon(Icons.add),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Add FAQ'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(controller: questionCtrl, decoration: const InputDecoration(labelText: 'Question')),
                      TextField(controller: answerCtrl, decoration: const InputDecoration(labelText: 'Answer')),
                    ],
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                    ElevatedButton(
                      onPressed: () async {
                        final firestore = ref.read(firestoreServiceProvider);
                        final q = questionCtrl.text.trim();
                        final a = answerCtrl.text.trim();
                        if (q.isNotEmpty && a.isNotEmpty) {
                          final id = 'faq_${DateTime.now().millisecondsSinceEpoch}';
                          await firestore.saveFAQ(id, {'question': q, 'answer': a, 'category': 'General'});
                          ref.invalidate(adminFAQsProvider);
                          Navigator.pop(context);
                        }
                      },
                      child: const Text('Add'),
                    )
                  ],
                ),
              );
            },
          ),
          body: list.isEmpty
              ? const Center(child: Text('No FAQs. Seed demo data.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final faq = list[index];
                    return Card(
                      child: ListTile(
                        title: Text(faq['question'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(faq['answer'] ?? ''),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () async {
                            final firestore = ref.read(firestoreServiceProvider);
                            await firestore.deleteFAQ(faq['id']);
                            ref.invalidate(adminFAQsProvider);
                          },
                        ),
                      ),
                    );
                  },
                ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error: $err')),
    );
  }

  // Promo Codes Sub-Tab
  Widget _buildPromosTab() {
    final promoAsync = ref.watch(adminPromoCodesProvider);
    final codeCtrl = TextEditingController();
    final valCtrl = TextEditingController();

    return promoAsync.when(
      data: (list) {
        return Scaffold(
          floatingActionButton: FloatingActionButton(
            mini: true,
            backgroundColor: AppConstants.primaryColor,
            foregroundColor: Colors.white,
            child: const Icon(Icons.add),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Add Promo Code'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(controller: codeCtrl, decoration: const InputDecoration(labelText: 'Promo Code (e.g. SAVE50)')),
                      TextField(controller: valCtrl, decoration: const InputDecoration(labelText: 'Discount Value (Rs. or %)')),
                    ],
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                    ElevatedButton(
                      onPressed: () async {
                        final firestore = ref.read(firestoreServiceProvider);
                        final code = codeCtrl.text.trim().toUpperCase();
                        final val = double.tryParse(valCtrl.text) ?? 10.0;
                        if (code.isNotEmpty) {
                          await firestore.savePromoCode(code, {
                            'discount_type': 'percentage',
                            'discount_value': val,
                            'valid_until': DateTime.now().add(const Duration(days: 30)).toIso8601String(),
                            'usage_limit': 100,
                            'used_count': 0,
                            'min_fee': 500,
                          });
                          ref.invalidate(adminPromoCodesProvider);
                          Navigator.pop(context);
                        }
                      },
                      child: const Text('Add'),
                    )
                  ],
                ),
              );
            },
          ),
          body: list.isEmpty
              ? const Center(child: Text('No promo codes. Seed demo data.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final promo = list[index];
                    return Card(
                      child: ListTile(
                        title: Text(promo['id'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('Value: ${promo['discount_value']}% | Valid until: ${promo['valid_until']?.toString().substring(0,10)}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () async {
                            final firestore = ref.read(firestoreServiceProvider);
                            await firestore.deletePromoCode(promo['id']);
                            ref.invalidate(adminPromoCodesProvider);
                          },
                        ),
                      ),
                    );
                  },
                ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error: $err')),
    );
  }
}

// --------------------------------------------------------------------------------
// 8. Reports & Analytics Download View
// --------------------------------------------------------------------------------
class ReportsExportView extends StatelessWidget {
  const ReportsExportView({super.key});

  Widget _buildReportRow(BuildContext context, String name, String desc) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            const Icon(Icons.assessment, size: 40, color: AppConstants.primaryColor),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(desc, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                ],
              ),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.download),
              label: const Text('Download CSV'),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$name compiled and exported to CSV! Check Downloads.')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Export Platform Reports',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text('Compile records and export them in standardized CSV/Excel tables.', style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 20),
        _buildReportRow(context, 'Monthly Revenue Report', 'Details platform commission earnings, tax breakdowns, and net provider payout balances.'),
        _buildReportRow(context, 'Doctor Performance Report', 'Overview of provider listings: rating aggregates, cancellation frequency ratios, acceptance speeds.'),
        _buildReportRow(context, 'Patient Activity Report', 'Lists user registrations, average consultation spends, recurring subscription volumes.'),
        _buildReportRow(context, 'Refund Report', 'Ledger of all processed cancellations and transactional refunds details.'),
      ],
    );
  }
}

// --------------------------------------------------------------------------------
// 9. Push Notifications View
// --------------------------------------------------------------------------------
class NotificationsView extends ConsumerWidget {
  final TextEditingController titleCtrl;
  final TextEditingController bodyCtrl;
  final TextEditingController userIdCtrl;
  final String audience;
  final String deepLink;
  final ValueChanged<String?> onAudienceChanged;
  final ValueChanged<String?> onDeepLinkChanged;

  const NotificationsView({
    super.key,
    required this.titleCtrl,
    required this.bodyCtrl,
    required this.userIdCtrl,
    required this.audience,
    required this.deepLink,
    required this.onAudienceChanged,
    required this.onDeepLinkChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(adminNotificationsLogProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > 750;

    Widget composerSection() {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Compose Notification Alert', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            
            DropdownButtonFormField<String>(
              value: audience,
              decoration: const InputDecoration(labelText: 'Target Audience', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'all_patients', child: Text('All Patients')),
                DropdownMenuItem(value: 'all_doctors', child: Text('All Doctors')),
                DropdownMenuItem(value: 'specific_user', child: Text('Specific User UID')),
              ],
              onChanged: onAudienceChanged,
            ),
            const SizedBox(height: 16),
            
            if (audience == 'specific_user') ...[
              TextField(
                controller: userIdCtrl,
                decoration: const InputDecoration(labelText: 'User UID / Doctor ID', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
            ],

            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Notification Title', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            
            TextField(
              controller: bodyCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Alert Message Body', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: deepLink,
              decoration: const InputDecoration(labelText: 'Deep Link Screen Action', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'booking', child: Text('Onboarding Booking Screen')),
                DropdownMenuItem(value: 'prescriptions', child: Text('My Prescriptions Screen')),
                DropdownMenuItem(value: 'earnings', child: Text('Earnings Dashboard')),
              ],
              onChanged: onDeepLinkChanged,
            ),
            const SizedBox(height: 24),
            
            CustomButton(
              text: 'Broadcast Push Notification',
              color: Colors.purple,
              onPressed: () async {
                final title = titleCtrl.text.trim();
                final body = bodyCtrl.text.trim();
                if (title.isEmpty || body.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please complete Title and Body fields.')),
                  );
                  return;
                }

                final firestore = ref.read(firestoreServiceProvider);
                final log = NotificationLogModel(
                  notificationId: 'notif_${DateTime.now().millisecondsSinceEpoch}',
                  title: title,
                  body: body,
                  targetAudience: audience,
                  targetUserId: audience == 'specific_user' ? userIdCtrl.text.trim() : null,
                  sentAt: DateTime.now(),
                  sentBy: 'sys_admin',
                );

                await firestore.saveNotificationLog(log);
                
                titleCtrl.clear();
                bodyCtrl.clear();
                userIdCtrl.clear();
                ref.invalidate(adminNotificationsLogProvider);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Notification broadcast successfully processed & logged!')),
                );
              },
            ),
          ],
        ),
      );
    }

    Widget historySection(List<NotificationLogModel> logs) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text('Broadcast Campaigns History', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: logs.length,
              itemBuilder: (context, index) {
                final log = logs[index];
                return ListTile(
                  leading: const Icon(Icons.campaign, color: Colors.purple),
                  title: Text(log.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${log.body}\nTarget: ${log.targetAudience}'),
                  trailing: Text(log.sentAt.toLocal().toString().substring(11,16)),
                  isThreeLine: true,
                );
              },
            ),
          ),
        ],
      );
    }

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            Expanded(flex: 1, child: composerSection()),
            const VerticalDivider(),
            Expanded(
              flex: 1,
              child: logsAsync.when(
                data: (logs) => historySection(logs),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(child: Text('Error: $err')),
              ),
            ),
          ],
        ),
      );
    } else {
      return DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: TabBar(
            labelColor: AppConstants.primaryColor,
            unselectedLabelColor: Colors.grey,
            indicatorColor: AppConstants.primaryColor,
            tabs: const [
              Tab(icon: Icon(Icons.edit_note), text: 'Compose'),
              Tab(icon: Icon(Icons.history), text: 'History'),
            ],
          ),
          body: TabBarView(
            children: [
              composerSection(),
              logsAsync.when(
                data: (logs) => historySection(logs),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(child: Text('Error: $err')),
              ),
            ],
          ),
        ),
      );
    }
  }
}

// --------------------------------------------------------------------------------
// 10. Support Tickets Helpdesk View
// --------------------------------------------------------------------------------
class SupportTicketsView extends ConsumerStatefulWidget {
  final TextEditingController replyCtrl;
  const SupportTicketsView({super.key, required this.replyCtrl});

  @override
  ConsumerState<SupportTicketsView> createState() => _SupportTicketsViewState();
}

class _SupportTicketsViewState extends ConsumerState<SupportTicketsView> {
  SupportTicketModel? _selectedTicket;

  Widget _buildTicketsList(List<SupportTicketModel> tickets, SupportTicketModel? activeTicket, bool isDark) {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: tickets.length,
      itemBuilder: (context, idx) {
        final ticket = tickets[idx];
        Color priorityCol = Colors.green;
        if (ticket.priority == 'high') priorityCol = Colors.red;
        if (ticket.priority == 'medium') priorityCol = Colors.orange;

        final isSel = activeTicket?.ticketId == ticket.ticketId;

        return Card(
          color: isSel ? AppConstants.primaryColor.withOpacity(0.1) : (isDark ? AppConstants.cardColorDark : Colors.white),
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            onTap: () => setState(() => _selectedTicket = ticket),
            leading: Icon(Icons.circle, color: priorityCol, size: 16),
            title: Text(ticket.subject, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Category: ${ticket.category} | ${ticket.userName} (${ticket.userRole})'),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: ticket.status == 'open' ? Colors.red.withOpacity(0.1) : Colors.blue.withOpacity(0.1),
              ),
              child: Text(ticket.status.toUpperCase(), style: TextStyle(color: ticket.status == 'open' ? Colors.red : Colors.blue, fontSize: 10, fontWeight: FontWeight.bold)),
            ),
          ),
        );
      },
    );
  }

  Widget _buildChatSection(SupportTicketModel activeTicket, bool isDark, bool isMobile) {
    return Column(
      children: [
        // Ticket header
        Container(
          padding: const EdgeInsets.all(16),
          color: isDark ? AppConstants.cardColorDark : Colors.grey[100],
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (isMobile) ...[
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => setState(() => _selectedTicket = null),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Subject: ${activeTicket.subject}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16), overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Text('User: ${activeTicket.userName} | Role: ${activeTicket.userRole.toUpperCase()}', overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              if (activeTicket.status != 'resolved')
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: isMobile ? const EdgeInsets.symmetric(horizontal: 10, vertical: 8) : null,
                  ),
                  onPressed: () async {
                    final firestore = ref.read(firestoreServiceProvider);
                    await firestore.updateTicketStatus(activeTicket.ticketId, 'resolved', resolutionNote: 'Resolved by Admin reply.');
                    ref.invalidate(adminSupportTicketsProvider);
                    if (isMobile) {
                      setState(() => _selectedTicket = null);
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Support ticket marked as RESOLVED.')),
                    );
                  },
                  child: Text('Resolve', style: TextStyle(fontSize: isMobile ? 12 : 14)),
                )
            ],
          ),
        ),
        
        // Messages list
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: activeTicket.messages.length,
            itemBuilder: (context, mIdx) {
              final msg = activeTicket.messages[mIdx];
              final isAdmin = msg.senderId == 'admin' || msg.senderId.startsWith('mock_admin');
              return Align(
                alignment: isAdmin ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: isAdmin 
                        ? AppConstants.primaryColor.withOpacity(0.2) 
                        : (isDark ? Colors.grey[800] : Colors.grey[200]),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(msg.senderName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.blueAccent)),
                      const SizedBox(height: 4),
                      Text(msg.message),
                      const SizedBox(height: 4),
                      Text(msg.timestamp.toString().substring(11, 16), style: const TextStyle(color: Colors.grey, fontSize: 9)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        
        // Input box
        if (activeTicket.status != 'resolved')
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: widget.replyCtrl,
                    decoration: const InputDecoration(hintText: 'Type resolution message...', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send, color: AppConstants.primaryColor),
                  onPressed: () async {
                    final text = widget.replyCtrl.text.trim();
                    if (text.isEmpty) return;

                    final firestore = ref.read(firestoreServiceProvider);
                    final msg = TicketMessage(
                      senderId: 'admin',
                      senderName: 'Super Admin',
                      message: text,
                      timestamp: DateTime.now(),
                    );

                    await firestore.replyToTicket(activeTicket.ticketId, msg);
                    widget.replyCtrl.clear();
                    ref.invalidate(adminSupportTicketsProvider);
                  },
                )
              ],
            ),
          )
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ticketsAsync = ref.watch(adminSupportTicketsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= 750;

    return ticketsAsync.when(
      data: (tickets) {
        if (tickets.isEmpty) {
          return const Center(child: Text('No support tickets filed. Seed demo data.'));
        }

        // Highlight selected ticket updates
        final activeTicket = _selectedTicket == null 
            ? null 
            : tickets.firstWhere((t) => t.ticketId == _selectedTicket!.ticketId, orElse: () => _selectedTicket!);

        if (isMobile) {
          if (activeTicket == null) {
            return _buildTicketsList(tickets, activeTicket, isDark);
          } else {
            return _buildChatSection(activeTicket, isDark, true);
          }
        } else {
          return Row(
            children: [
              // Left list of tickets
              Expanded(
                flex: 2,
                child: _buildTicketsList(tickets, activeTicket, isDark),
              ),
              const VerticalDivider(),
              // Right chat conversation panel
              Expanded(
                flex: 3,
                child: activeTicket == null
                    ? const Center(child: Text('Select a support ticket from the list to reply.'))
                    : _buildChatSection(activeTicket, isDark, false),
              ),
            ],
          );
        }
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error: $err')),
    );
  }
}

// --------------------------------------------------------------------------------
// 11. Settings & Configuration View
// --------------------------------------------------------------------------------
class PlatformSettingsView extends ConsumerStatefulWidget {
  final TextEditingController commissionCtrl;
  final TextEditingController minWithdrawalCtrl;
  final TextEditingController cancellationCtrl;
  final TextEditingController durationCtrl;

  const PlatformSettingsView({
    super.key,
    required this.commissionCtrl,
    required this.minWithdrawalCtrl,
    required this.cancellationCtrl,
    required this.durationCtrl,
  });

  @override
  ConsumerState<PlatformSettingsView> createState() => _PlatformSettingsViewState();
}

class _PlatformSettingsViewState extends ConsumerState<PlatformSettingsView> {
  bool _isLoaded = false;
  bool _enableRecording = true;
  bool _allowCallAtAnyTime = false;
  bool _deactivateCallOption = false;

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(adminPlatformSettingsProvider);

    return settingsAsync.when(
      data: (settings) {
        if (!_isLoaded) {
          widget.commissionCtrl.text = settings.commissionPercentage.toString();
          widget.minWithdrawalCtrl.text = settings.minWithdrawalAmount.toString();
          widget.cancellationCtrl.text = settings.cancellationHoursBefore.toString();
          widget.durationCtrl.text = settings.maxCallDurationMinutes.toString();
          _enableRecording = settings.enableCallRecording;
          _allowCallAtAnyTime = settings.allowCallAtAnyTime;
          _deactivateCallOption = settings.deactivateCallOption;
          _isLoaded = true;
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Global Platform Configuration', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              
              TextField(
                controller: widget.commissionCtrl,
                decoration: const InputDecoration(labelText: 'Platform Commission Fee Percentage (%)', border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              
              TextField(
                controller: widget.minWithdrawalCtrl,
                decoration: const InputDecoration(labelText: 'Minimum Withdrawal Limit (Rs.)', border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              
              TextField(
                controller: widget.cancellationCtrl,
                decoration: const InputDecoration(labelText: 'Allowed Cancellation Window (Hours prior to Appointment)', border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              
              TextField(
                controller: widget.durationCtrl,
                decoration: const InputDecoration(labelText: 'Maximum Call Duration (Minutes)', border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              
              SwitchListTile(
                title: const Text('Enable Automated Call Recording'),
                subtitle: const Text('Records and saves consulting videos inside secure Firebase storage buckets.'),
                value: _enableRecording,
                activeColor: AppConstants.primaryColor,
                onChanged: (val) => setState(() => _enableRecording = val),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Allow Calls At Any Time'),
                subtitle: const Text('Allows patients to start consultation calls at any time, bypassing the 5-minute pre-slot restriction.'),
                value: _allowCallAtAnyTime,
                activeColor: AppConstants.primaryColor,
                onChanged: (val) => setState(() => _allowCallAtAnyTime = val),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Deactivate Call Option'),
                subtitle: const Text('Completely disables and hides the "Start Call" button for patients across all appointments.'),
                value: _deactivateCallOption,
                activeColor: Colors.redAccent,
                onChanged: (val) => setState(() => _deactivateCallOption = val),
              ),
              const SizedBox(height: 24),
              
              CustomButton(
                text: 'Save Platform Settings',
                onPressed: () async {
                  final firestore = ref.read(firestoreServiceProvider);
                  final commission = int.tryParse(widget.commissionCtrl.text) ?? settings.commissionPercentage;
                  final minWithdrawal = double.tryParse(widget.minWithdrawalCtrl.text) ?? settings.minWithdrawalAmount;
                  final cancelHours = int.tryParse(widget.cancellationCtrl.text) ?? settings.cancellationHoursBefore;
                  final duration = int.tryParse(widget.durationCtrl.text) ?? settings.maxCallDurationMinutes;

                  final updated = PlatformSettingsModel(
                    settingId: 'platform_config',
                    commissionPercentage: commission,
                    minWithdrawalAmount: minWithdrawal,
                    cancellationHoursBefore: cancelHours,
                    maxCallDurationMinutes: duration,
                    enableCallRecording: _enableRecording,
                    allowCallAtAnyTime: _allowCallAtAnyTime,
                    deactivateCallOption: _deactivateCallOption,
                  );

                  await firestore.savePlatformSettings(updated);
                  ref.invalidate(adminPlatformSettingsProvider);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Platform configuration updated successfully!')),
                  );
                },
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error loading settings: $err')),
    );
  }
}
