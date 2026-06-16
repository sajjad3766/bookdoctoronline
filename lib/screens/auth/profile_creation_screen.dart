import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../models/doctor_model.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../patient/patient_home_screen.dart';
import '../doctor/doctor_dashboard_screen.dart';

class ProfileCreationScreen extends ConsumerStatefulWidget {
  final String selectedRole;

  const ProfileCreationScreen({
    super.key,
    required this.selectedRole,
  });

  @override
  ConsumerState<ProfileCreationScreen> createState() => _ProfileCreationScreenState();
}

class _ProfileCreationScreenState extends ConsumerState<ProfileCreationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _ageController = TextEditingController();
  
  // Doctor specific controllers
  final _qualificationController = TextEditingController();
  final _experienceController = TextEditingController();
  final _feeController = TextEditingController();

  String _selectedGender = 'Male';
  String _selectedCity = 'Karachi';
  String _selectedSpecialty = 'General Physician';
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _ageController.dispose();
    _qualificationController.dispose();
    _experienceController.dispose();
    _feeController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final role = widget.selectedRole;
      final ageValue = int.tryParse(_ageController.text.trim()) ?? 0;

      // 1. Trigger signup auth and save user doc
      final user = await ref.read(authProvider.notifier).signUp(
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
            name: _nameController.text.trim(),
            role: role,
            phone: _phoneController.text.trim(),
            age: ageValue,
            gender: _selectedGender,
            city: _selectedCity,
          );

      // 2. If role is doctor, create doctor sub/root collection profile
      if (role == AppConstants.doctorRole) {
        final currentUserId = user.uid;
        if (currentUserId != null) {
          final doctorProfile = DoctorModel(
            doctorId: currentUserId,
            name: _nameController.text.trim(),
            specialty: _selectedSpecialty,
            qualification: _qualificationController.text.trim(),
            experienceYears: int.tryParse(_experienceController.text.trim()) ?? 2,
            consultationFee: double.tryParse(_feeController.text.trim()) ?? 500.0,
            rating: 4.5,
            totalReviews: 0,
            availableSlots: [
              // Pre-fill some standard demo slots for tomorrow at 9:00 AM, 10:00 AM, 11:00 AM etc.
              DateTime.now().add(const Duration(days: 1)).copyWith(hour: 9, minute: 0, second: 0, millisecond: 0).toIso8601String(),
              DateTime.now().add(const Duration(days: 1)).copyWith(hour: 9, minute: 30, second: 0, millisecond: 0).toIso8601String(),
              DateTime.now().add(const Duration(days: 1)).copyWith(hour: 10, minute: 0, second: 0, millisecond: 0).toIso8601String(),
              DateTime.now().add(const Duration(days: 1)).copyWith(hour: 14, minute: 0, second: 0, millisecond: 0).toIso8601String(),
              DateTime.now().add(const Duration(days: 1)).copyWith(hour: 15, minute: 30, second: 0, millisecond: 0).toIso8601String(),
            ],
            gender: _selectedGender,
            profilePic: 'https://images.unsplash.com/photo-1537368910025-700350fe46c7?auto=format&fit=crop&q=80&w=200',
          );

          await ref.read(firestoreServiceProvider).saveDoctorProfile(doctorProfile);
        }
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account registered successfully!')),
      );

      // Route
      if (role == AppConstants.doctorRole) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const DoctorDashboardScreen()),
          (route) => false,
        );
      } else {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const PatientHomeScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        if (e.toString().contains('CONFIGURATION_NOT_FOUND') || e.toString().contains('configuration-not-found')) {
          _showMockBypassDialog();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Registration failed: ${e.toString()}')),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMockBypassDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange[700]),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Firebase Config Issue'),
              ),
            ],
          ),
          content: const Text(
            'Email/Password Auth is not enabled in your Firebase Console (CONFIGURATION_NOT_FOUND).\n\n'
            'Would you like to bypass Firebase authentication and run the app in Mock Mode for local testing?',
          ),
          actions: [
            TextButton(
              child: const Text('Cancel'),
              onPressed: () => Navigator.pop(context),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConstants.primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Use Mock Mode'),
              onPressed: () async {
                Navigator.pop(context);
                setState(() => _isLoading = true);
                try {
                  final role = widget.selectedRole;
                  
                  // Force sign in using mock user
                  ref.read(authProvider.notifier).forceSignInMockUser(role);
                  
                  // If doctor, create local mock doctor info if needed
                  if (role == AppConstants.doctorRole) {
                    final currentUserId = ref.read(authProvider).value?.uid ?? 'mock_uid_123';
                    final doctorProfile = DoctorModel(
                      doctorId: currentUserId,
                      name: _nameController.text.trim().isNotEmpty ? _nameController.text.trim() : 'Dr. Ahmed Khan',
                      specialty: _selectedSpecialty,
                      qualification: _qualificationController.text.trim().isNotEmpty ? _qualificationController.text.trim() : 'FCPS',
                      experienceYears: int.tryParse(_experienceController.text.trim()) ?? 5,
                      consultationFee: double.tryParse(_feeController.text.trim()) ?? 1000.0,
                      rating: 4.5,
                      totalReviews: 0,
                      availableSlots: [
                        DateTime.now().add(const Duration(days: 1)).copyWith(hour: 9, minute: 0, second: 0, millisecond: 0).toIso8601String(),
                        DateTime.now().add(const Duration(days: 1)).copyWith(hour: 10, minute: 0, second: 0, millisecond: 0).toIso8601String(),
                      ],
                      gender: _selectedGender,
                      profilePic: 'https://images.unsplash.com/photo-1622253692010-333f2da6031d?auto=format&fit=crop&q=80&w=200',
                    );
                    try {
                      await ref.read(firestoreServiceProvider).saveDoctorProfile(doctorProfile);
                    } catch (fsError) {
                      debugPrint("Skipped saving doctor profile to Firestore in Mock Mode: $fsError");
                    }
                  }
                  
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Logged in successfully in Mock Mode!')),
                  );
                  
                  if (role == AppConstants.doctorRole) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => const DoctorDashboardScreen()),
                      (route) => false,
                    );
                  } else {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => const PatientHomeScreen()),
                      (route) => false,
                    );
                  }
                } catch (err) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Failed to enter Mock Mode: $err')),
                    );
                  }
                } finally {
                  if (mounted) setState(() => _isLoading = false);
                }
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final roleColor = widget.selectedRole == AppConstants.doctorRole 
        ? AppConstants.secondaryColor 
        : AppConstants.primaryColor;

    return Scaffold(
      backgroundColor: isDark ? AppConstants.backgroundColorDark : AppConstants.backgroundColorLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Create Profile', style: TextStyle(fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: isDark ? Colors.white : Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Onboarding Details',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'Fill in your details below to setup your customized profile experience.',
                  style: TextStyle(fontSize: 13, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                ),
                const Divider(height: 32),

                // Name field
                CustomTextField(
                  controller: _nameController,
                  labelText: 'Full Name',
                  hintText: 'Enter first & last name',
                  prefixIcon: Icons.person_outline,
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Name is required';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Email field
                CustomTextField(
                  controller: _emailController,
                  labelText: 'Email Address',
                  hintText: 'name@example.com',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Email is required';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Password field
                CustomTextField(
                  controller: _passwordController,
                  labelText: 'Password',
                  hintText: 'Minimum 6 characters',
                  prefixIcon: Icons.lock_outline,
                  isPassword: true,
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Password is required';
                    if (value.length < 6) return 'Password must be at least 6 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Phone field
                CustomTextField(
                  controller: _phoneController,
                  labelText: 'Phone Number',
                  hintText: '+92 300 1234567',
                  prefixIcon: Icons.phone_android,
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Phone number is required';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    // Age
                    Expanded(
                      child: CustomTextField(
                        controller: _ageController,
                        labelText: 'Age',
                        hintText: '30',
                        prefixIcon: Icons.calendar_today,
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Required';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Gender Selector
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedGender,
                        decoration: InputDecoration(
                          labelText: 'Gender',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppConstants.borderRadius)),
                          filled: true,
                          fillColor: isDark ? AppConstants.cardColorDark : Colors.white,
                        ),
                        items: ['Male', 'Female', 'Other']
                            .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedGender = val);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // City Selector
                DropdownButtonFormField<String>(
                  value: _selectedCity,
                  decoration: InputDecoration(
                    labelText: 'City Location',
                    prefixIcon: const Icon(Icons.location_city, color: AppConstants.primaryColor),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppConstants.borderRadius)),
                    filled: true,
                    fillColor: isDark ? AppConstants.cardColorDark : Colors.white,
                  ),
                  items: AppConstants.cities
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedCity = val);
                  },
                ),
                const SizedBox(height: 16),

                // DOCTOR SPECIFIC ONBOARDING QUESTIONS
                if (widget.selectedRole == AppConstants.doctorRole) ...[
                  const Divider(height: 32),
                  const Text(
                    'Professional Qualifications',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppConstants.secondaryColor),
                  ),
                  const SizedBox(height: 16),

                  // Specialty dropdown
                  DropdownButtonFormField<String>(
                    value: _selectedSpecialty,
                    decoration: InputDecoration(
                      labelText: 'Medical Specialty',
                      prefixIcon: const Icon(Icons.star_outline, color: AppConstants.secondaryColor),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppConstants.borderRadius)),
                      filled: true,
                      fillColor: isDark ? AppConstants.cardColorDark : Colors.white,
                    ),
                    items: AppConstants.specialties
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedSpecialty = val);
                    },
                  ),
                  const SizedBox(height: 16),

                  // Qualification field (MBBS, FCPS...)
                  CustomTextField(
                    controller: _qualificationController,
                    labelText: 'Qualification (e.g. MBBS, FCPS)',
                    hintText: 'Enter medical degrees',
                    prefixIcon: Icons.workspace_premium_outlined,
                    validator: (value) {
                      if (widget.selectedRole == AppConstants.doctorRole && (value == null || value.isEmpty)) {
                        return 'Qualification details are required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      // Experience Years
                      Expanded(
                        child: CustomTextField(
                          controller: _experienceController,
                          labelText: 'Experience (Years)',
                          hintText: '5',
                          prefixIcon: Icons.timeline,
                          keyboardType: TextInputType.number,
                          validator: (value) {
                            if (widget.selectedRole == AppConstants.doctorRole && (value == null || value.isEmpty)) {
                              return 'Required';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 16),

                      // Fee
                      Expanded(
                        child: CustomTextField(
                          controller: _feeController,
                          labelText: 'Fee (PKR)',
                          hintText: '1000',
                          prefixIcon: Icons.attach_money,
                          keyboardType: TextInputType.number,
                          validator: (value) {
                            if (widget.selectedRole == AppConstants.doctorRole && (value == null || value.isEmpty)) {
                              return 'Required';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 32),

                CustomButton(
                  text: 'Register Account',
                  color: roleColor,
                  isLoading: _isLoading,
                  onPressed: _handleRegister,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
