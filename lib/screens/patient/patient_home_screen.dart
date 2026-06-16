import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/appointment_provider.dart';
import '../../widgets/doctor_card.dart';
import '../auth/role_selection_screen.dart';
import 'doctor_profile_screen.dart';
import 'my_appointments_screen.dart';

class PatientHomeScreen extends ConsumerWidget {
  const PatientHomeScreen({super.key});

  void _showFilterBottomSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return const FilterBottomSheet();
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final userState = ref.watch(authProvider);
    final doctorsState = ref.watch(filteredDoctorsProvider);
    
    final searchController = TextEditingController(text: ref.read(doctorSearchQueryProvider));
    final activeSpecialty = ref.watch(specialtyFilterProvider);

    final patient = userState.value;

    return Scaffold(
      backgroundColor: isDark ? AppConstants.backgroundColorDark : AppConstants.backgroundColorLight,
      appBar: AppBar(
        title: const Text('BookDoctor Online', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month, color: AppConstants.primaryColor),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const MyAppointmentsScreen()),
              );
            },
          ),
        ],
      ),
      drawer: Drawer(
        child: Container(
          color: isDark ? AppConstants.backgroundColorDark : Colors.white,
          child: Column(
            children: [
              UserAccountsDrawerHeader(
                decoration: const BoxDecoration(color: AppConstants.primaryColor),
                currentAccountPicture: CircleAvatar(
                  backgroundImage: NetworkImage(
                    patient?.profilePic.isNotEmpty == true 
                        ? patient!.profilePic 
                        : 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&q=80&w=200',
                  ),
                ),
                accountName: Text(patient?.name ?? 'Loading User...', style: const TextStyle(fontWeight: FontWeight.bold)),
                accountEmail: Text(patient?.email ?? ''),
              ),
              ListTile(
                leading: const Icon(Icons.home, color: AppConstants.primaryColor),
                title: const Text('Home Dashboard'),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.calendar_today, color: AppConstants.primaryColor),
                title: const Text('My Appointments'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const MyAppointmentsScreen()),
                  );
                },
              ),
              
              // Subscription mock toggle
              SwitchListTile(
                secondary: const Icon(Icons.workspace_premium, color: AppConstants.secondaryColor),
                title: const Text('Corporate Sub'),
                subtitle: const Text('Bypass billing screen'),
                value: patient?.isSubscriptionActive ?? false,
                onChanged: (val) {
                  ref.read(authProvider.notifier).toggleSubscription(val);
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
            // Top Welcome Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello, ${patient?.name ?? "Guest User"}!',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 14, color: AppConstants.primaryColor),
                      const SizedBox(width: 4),
                      Text(
                        '${patient?.city ?? "Karachi"}, Pakistan',
                        style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 13),
                      ),
                      const Spacer(),
                      if (patient?.isSubscriptionActive == true)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppConstants.secondaryColor.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Corporate subscription active',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppConstants.secondaryColor),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // Search Bar & Filter Button
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark ? AppConstants.cardColorDark : Colors.white,
                        borderRadius: BorderRadius.circular(AppConstants.borderRadius),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      child: TextField(
                        controller: searchController,
                        decoration: const InputDecoration(
                          hintText: 'Search Doctor by Name...',
                          prefixIcon: Icon(Icons.search, color: AppConstants.primaryColor),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 14),
                        ),
                        onChanged: (val) {
                          ref.read(doctorSearchQueryProvider.notifier).state = val;
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Filter Toggle Trigger
                  GestureDetector(
                    onTap: () => _showFilterBottomSheet(context, ref),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppConstants.primaryColor,
                        borderRadius: BorderRadius.circular(AppConstants.borderRadius),
                      ),
                      child: const Icon(Icons.tune, color: Colors.white),
                    ),
                  )
                ],
              ),
            ),

            // Specialty categories Horizontal list
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                'Doctor Specialties',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 40,
              child: ListView.builder(
                padding: const EdgeInsets.only(left: 16),
                scrollDirection: Axis.horizontal,
                itemCount: AppConstants.specialties.length + 1,
                itemBuilder: (context, index) {
                  final category = index == 0 ? 'All' : AppConstants.specialties[index - 1];
                  final isSelected = activeSpecialty == category;

                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      label: Text(category),
                      selected: isSelected,
                      selectedColor: AppConstants.primaryColor,
                      backgroundColor: isDark ? AppConstants.cardColorDark : Colors.white,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : (isDark ? Colors.white : Colors.black87),
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                      onSelected: (selected) {
                        if (selected) {
                          ref.read(specialtyFilterProvider.notifier).state = category;
                        }
                      },
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),

            // List of Doctors
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                'Available Specialists',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 10),

            Expanded(
              child: doctorsState.when(
                data: (doctors) {
                  if (doctors.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.person_search, size: 64, color: Colors.grey.withOpacity(0.5)),
                          const SizedBox(height: 12),
                          const Text('No doctors found matching filters.'),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: doctors.length,
                    itemBuilder: (context, index) {
                      final doc = doctors[index];
                      return DoctorCard(
                        doctor: doc,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => DoctorProfileScreen(doctor: doc),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppConstants.primaryColor),
                ),
                error: (err, stack) => Center(
                  child: Text('Error loading specialists: $err'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Specialty dynamic bottom filters drawer helper
class FilterBottomSheet extends ConsumerWidget {
  const FilterBottomSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final gender = ref.watch(genderFilterProvider);
    final minFee = ref.watch(minFeeFilterProvider);
    final maxFee = ref.watch(maxFeeFilterProvider);
    final minRating = ref.watch(minRatingFilterProvider);
    final availableToday = ref.watch(availableTodayFilterProvider);

    return Padding(
      padding: EdgeInsets.only(
        left: 20.0,
        right: 20.0,
        top: 20.0,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24.0,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Filter Doctors',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              )
            ],
          ),
          const Divider(),
          const SizedBox(height: 16),

          // Gender select
          const Text('Doctor Gender', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 8),
          Row(
            children: ['All', 'Male', 'Female'].map((g) {
              final isSel = gender == g;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ChoiceChip(
                  label: Text(g),
                  selected: isSel,
                  selectedColor: AppConstants.primaryColor,
                  onSelected: (val) {
                    if (val) ref.read(genderFilterProvider.notifier).state = g;
                  },
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          // Fee range slider
          Text(
            'Fee Range: PKR ${minFee.toInt()} - PKR ${maxFee.toInt()}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          RangeSlider(
            values: RangeValues(minFee, maxFee),
            min: 0.0,
            max: 5000.0,
            divisions: 50,
            labels: RangeLabels('PKR ${minFee.toInt()}', 'PKR ${maxFee.toInt()}'),
            activeColor: AppConstants.primaryColor,
            inactiveColor: AppConstants.primaryColor.withOpacity(0.2),
            onChanged: (values) {
              ref.read(minFeeFilterProvider.notifier).state = values.start;
              ref.read(maxFeeFilterProvider.notifier).state = values.end;
            },
          ),
          const SizedBox(height: 20),

          // Minimum ratings
          Text(
            'Minimum Rating: ${minRating.toStringAsFixed(1)} Stars',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          Slider(
            value: minRating,
            min: 0.0,
            max: 5.0,
            divisions: 10,
            label: minRating.toString(),
            activeColor: AppConstants.primaryColor,
            onChanged: (val) {
              ref.read(minRatingFilterProvider.notifier).state = val;
            },
          ),
          const SizedBox(height: 20),

          // Today availability switch
          SwitchListTile(
            title: const Text('Available Today', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            subtitle: const Text('Show doctors with open slots for today'),
            value: availableToday,
            activeColor: AppConstants.primaryColor,
            contentPadding: EdgeInsets.zero,
            onChanged: (val) {
              ref.read(availableTodayFilterProvider.notifier).state = val;
            },
          ),
          const SizedBox(height: 24),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    // Reset all filters to default
                    ref.read(genderFilterProvider.notifier).state = 'All';
                    ref.read(minFeeFilterProvider.notifier).state = 0.0;
                    ref.read(maxFeeFilterProvider.notifier).state = 5000.0;
                    ref.read(minRatingFilterProvider.notifier).state = 0.0;
                    ref.read(availableTodayFilterProvider.notifier).state = false;
                    Navigator.pop(context);
                  },
                  child: const Text('Reset All'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Apply Filters', style: TextStyle(color: Colors.white)),
                ),
              )
            ],
          )
        ],
      ),
    );
  }
}
