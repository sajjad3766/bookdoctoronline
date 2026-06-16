import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../constants/app_constants.dart';
import '../../models/appointment_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/appointment_provider.dart';
import '../../widgets/appointment_card.dart';
import '../auth/role_selection_screen.dart';
import '../patient/video_consultation_screen.dart';
import 'edit_slots_screen.dart';
import 'doctor_earnings_screen.dart';

class DoctorDashboardScreen extends ConsumerStatefulWidget {
  const DoctorDashboardScreen({super.key});

  @override
  ConsumerState<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends ConsumerState<DoctorDashboardScreen> {
  String _selectedTab = 'today'; // 'today' or 'upcoming'

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final userState = ref.watch(authProvider);
    final appointmentsState = ref.watch(doctorAppointmentsProvider);

    final doctor = userState.value;

    return Scaffold(
      backgroundColor: isDark ? AppConstants.backgroundColorDark : AppConstants.backgroundColorLight,
      appBar: AppBar(
        title: const Text('Doctor Dashboard', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      drawer: Drawer(
        child: Container(
          color: isDark ? AppConstants.backgroundColorDark : Colors.white,
          child: Column(
            children: [
              UserAccountsDrawerHeader(
                decoration: const BoxDecoration(color: AppConstants.secondaryColor),
                currentAccountPicture: CircleAvatar(
                  backgroundImage: NetworkImage(
                    doctor?.profilePic.isNotEmpty == true 
                        ? doctor!.profilePic 
                        : 'https://images.unsplash.com/photo-1622253692010-333f2da6031d?auto=format&fit=crop&q=80&w=200',
                  ),
                ),
                accountName: Text(doctor?.name ?? 'Dr. Loading...', style: const TextStyle(fontWeight: FontWeight.bold)),
                accountEmail: Text(doctor?.email ?? ''),
              ),
              ListTile(
                leading: const Icon(Icons.dashboard, color: AppConstants.secondaryColor),
                title: const Text('Dashboard Overview'),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.edit_calendar, color: AppConstants.secondaryColor),
                title: const Text('Manage Availability'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const EditSlotsScreen()),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.account_balance_wallet, color: AppConstants.secondaryColor),
                title: const Text('Earnings History'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const DoctorEarningsScreen()),
                  );
                },
              ),
              const Spacer(),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text('Sign Out', style: TextStyle(color: Colors.red)),
                onTap: () async {
                  await ref.read(authProvider.notifier).signOut();
                  if (context.mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => const RoleSelectionScreen()),
                      (route) => false,
                    );
                  }
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome banner block
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome back, ${doctor?.name ?? "Doctor"}!',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.medical_services, size: 14, color: AppConstants.secondaryColor),
                      const SizedBox(width: 4),
                      Text(
                        'General Consultation Panel',
                        style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 13),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Stat Summary Cards Grid (Today, Upcoming, Earnings)
            appointmentsState.when(
              data: (appointments) {
                final nowStr = DateTime.now().toIso8601String().substring(0, 10);
                final todayAppts = appointments.where((appt) {
                  return appt.dateTime.toIso8601String().startsWith(nowStr);
                }).toList();

                // Tomorrow/Future appointments filter
                final todayMidnight = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day + 1);
                final upcomingAppts = appointments.where((appt) {
                  return appt.dateTime.isAfter(todayMidnight) || appt.dateTime.isAtSameMomentAs(todayMidnight);
                }).toList();

                final completedCount = appointments.where((appt) => appt.status == 'completed').length;
                final totalEarnings = completedCount * 500.0; // PKR 500 per slot calculation

                return Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      _buildDashboardStatBox(context, 'Today Slots', '${todayAppts.length}', AppConstants.secondaryColor),
                      const SizedBox(width: 12),
                      _buildDashboardStatBox(context, 'Upcoming Slots', '${upcomingAppts.length}', AppConstants.primaryColor),
                      const SizedBox(width: 12),
                      _buildDashboardStatBox(context, 'Earnings', 'PKR ${totalEarnings.toInt()}', Colors.green),
                    ],
                  ),
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 24.0),
                child: Center(child: CircularProgressIndicator(color: AppConstants.secondaryColor)),
              ),
              error: (err, s) => const SizedBox(height: 100),
            ),

            // Tab Selector Row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  _buildTabButton(
                    label: 'Today\'s Agenda',
                    isSelected: _selectedTab == 'today',
                    onTap: () => setState(() => _selectedTab = 'today'),
                    isDark: isDark,
                  ),
                  const SizedBox(width: 12),
                  _buildTabButton(
                    label: 'Upcoming Schedule',
                    isSelected: _selectedTab == 'upcoming',
                    onTap: () => setState(() => _selectedTab = 'upcoming'),
                    isDark: isDark,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Appointments stream list
            Expanded(
              child: appointmentsState.when(
                data: (appointments) {
                  final nowStr = DateTime.now().toIso8601String().substring(0, 10);
                  final todayAppts = appointments.where((appt) {
                    return appt.dateTime.toIso8601String().startsWith(nowStr);
                  }).toList();

                  final todayMidnight = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day + 1);
                  final upcomingAppts = appointments.where((appt) {
                    return appt.dateTime.isAfter(todayMidnight) || appt.dateTime.isAtSameMomentAs(todayMidnight);
                  }).toList();

                  final List<AppointmentModel> selectedAppts = _selectedTab == 'today' ? todayAppts : upcomingAppts;

                  // Sort chronologically (earliest first)
                  selectedAppts.sort((a, b) => a.dateTime.compareTo(b.dateTime));

                  if (selectedAppts.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _selectedTab == 'today' ? Icons.event_available : Icons.event_busy,
                            size: 64,
                            color: Colors.grey.withOpacity(0.5),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _selectedTab == 'today'
                                ? 'No appointments scheduled for today.'
                                : 'No upcoming appointments scheduled.',
                            style: const TextStyle(color: Colors.grey, fontSize: 14),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: selectedAppts.length,
                    itemBuilder: (context, index) {
                      final appt = selectedAppts[index];
                      return AppointmentCard(
                        appointment: appt,
                        isDoctorRole: true,
                        isSubscriptionActive: false, // Not relevant for doctor card rules
                        onStartCall: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => VideoConsultationScreen(
                                appointment: appt,
                                isDoctorRole: true,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppConstants.secondaryColor),
                ),
                error: (err, stack) => Center(
                  child: Text('Error loading dashboard: $err'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardStatBox(BuildContext context, String label, String value, Color color) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: isDark ? AppConstants.cardColorDark : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border(left: BorderSide(color: color, width: 4)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 6,
              offset: const Offset(0, 3),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppConstants.secondaryColor
              : (isDark ? AppConstants.cardColorDark : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppConstants.secondaryColor
                : (isDark ? Colors.grey.shade800 : Colors.grey.shade300),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : (isDark ? Colors.grey.shade300 : Colors.black87),
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
