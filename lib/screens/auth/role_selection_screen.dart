import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../patient/patient_home_screen.dart';
import '../doctor/doctor_dashboard_screen.dart';
import '../admin/admin_dashboard_screen.dart';
import 'login_screen.dart';

class RoleSelectionScreen extends ConsumerWidget {
  const RoleSelectionScreen({super.key});

  Widget _buildRoleCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.borderRadius * 1.5)),
      color: isDark ? AppConstants.cardColorDark : Colors.white,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.borderRadius * 1.5),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 36, color: color),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 16, color: AppConstants.primaryColor),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppConstants.backgroundColorDark : AppConstants.backgroundColorLight,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              // Logo
              Row(
                children: [
                  const Icon(Icons.local_hospital, color: AppConstants.primaryColor, size: 32),
                  const SizedBox(width: 8),
                  Text(
                    AppConstants.appName,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 50),
              const Text(
                'Welcome to App!',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Please select your portal role to continue authentication.',
                style: TextStyle(
                  fontSize: 15,
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
              const SizedBox(height: 40),

              // Patient Card
              _buildRoleCard(
                context,
                title: 'Patient Portal',
                subtitle: 'Search expert doctors, book consultation slots, and join video calls.',
                icon: Icons.person_search,
                color: AppConstants.primaryColor,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LoginScreen(selectedRole: AppConstants.patientRole),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),

              // Doctor Card
              _buildRoleCard(
                context,
                title: 'Doctor Portal',
                subtitle: 'Manage schedules, review today\'s appointment slots, write digital prescriptions.',
                icon: Icons.medical_services,
                color: AppConstants.secondaryColor,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LoginScreen(selectedRole: AppConstants.doctorRole),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),

              // Admin Card
              _buildRoleCard(
                context,
                title: 'Admin Portal',
                subtitle: 'Manage doctors approval queue, block users, view transactions & reports.',
                icon: Icons.admin_panel_settings,
                color: Colors.purple,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LoginScreen(selectedRole: AppConstants.adminRole),
                    ),
                  );
                },
              ),

              const SizedBox(height: 80),

              // Quick testing bypass card (Virtual Sandbox)
              Center(
                child: Column(
                  children: [
                    Text(
                      'DEVELOPER SANDBOX BYPASS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                        color: isDark ? Colors.grey[500] : Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      alignment: WrapAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          icon: const Icon(Icons.person, size: 16),
                          label: const Text('Mock Patient'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppConstants.primaryColor,
                            side: const BorderSide(color: AppConstants.primaryColor),
                          ),
                          onPressed: () {
                            ref.read(authProvider.notifier).forceSignInMockUser(AppConstants.patientRole);
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(builder: (context) => const PatientHomeScreen()),
                            );
                          },
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.medical_services, size: 16),
                          label: const Text('Mock Doctor'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppConstants.secondaryColor,
                            side: const BorderSide(color: AppConstants.secondaryColor),
                          ),
                          onPressed: () {
                            ref.read(authProvider.notifier).forceSignInMockUser(AppConstants.doctorRole);
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(builder: (context) => const DoctorDashboardScreen()),
                            );
                          },
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.admin_panel_settings, size: 16),
                          label: const Text('Mock Admin'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.purple,
                            side: const BorderSide(color: Colors.purple),
                          ),
                          onPressed: () {
                            ref.read(authProvider.notifier).forceSignInMockUser(AppConstants.adminRole);
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(builder: (context) => const AdminDashboardScreen()),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
