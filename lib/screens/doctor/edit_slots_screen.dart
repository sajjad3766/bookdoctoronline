import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../constants/app_constants.dart';
import '../../models/doctor_model.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/custom_button.dart';

class EditSlotsScreen extends ConsumerStatefulWidget {
  const EditSlotsScreen({super.key});

  @override
  ConsumerState<EditSlotsScreen> createState() => _EditSlotsScreenState();
}

class _EditSlotsScreenState extends ConsumerState<EditSlotsScreen> {
  DateTime _selectedDate = DateTime.now(); // Default today
  List<String> _currentActiveSlots = [];
  bool _isLoading = false;
  DoctorModel? _doctorModel;

  final List<String> _allPossibleTimeStrings = [
    '09:00', '09:30', '10:00', '10:30', '11:00', '11:30',
    '12:00', '12:30', '14:00', '14:30', '15:00', '15:30',
    '16:00', '16:30', '17:00', '17:30', '18:00', '18:30',
    '19:00', '19:30', '20:00', '20:30'
  ];

  @override
  void initState() {
    super.initState();
    _loadDoctorData();
  }

  Future<void> _loadDoctorData() async {
    final user = ref.read(authProvider).value;
    if (user == null) return;

    setState(() => _isLoading = true);
    try {
      final doc = await ref.read(firestoreServiceProvider).getDoctorProfile(user.uid);
      if (doc != null) {
        setState(() {
          _doctorModel = doc;
          _currentActiveSlots = List<String>.from(doc.availableSlots);
        });
      }
    } catch (e) {
      debugPrint("Error loading doctor profile for slots: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  List<DateTime> _getNext7Days() {
    return List.generate(7, (i) => DateTime.now().add(Duration(days: i))); // Include today
  }

  void _toggleSlot(String timeStr) {
    final datePrefix = DateFormat('yyyy-MM-dd').format(_selectedDate);
    // Combine date prefix and time string to form ISO slot format
    final slotIso = '${datePrefix}T$timeStr:00';

    setState(() {
      if (_currentActiveSlots.contains(slotIso)) {
        _currentActiveSlots.remove(slotIso);
      } else {
        _currentActiveSlots.add(slotIso);
      }
    });
  }

  Future<void> _saveSlots() async {
    if (_doctorModel == null) return;
    
    setState(() => _isLoading = true);
    try {
      // Sort slot list chronologically
      _currentActiveSlots.sort();

      final updatedDoctor = _doctorModel!.copyWith(availableSlots: _currentActiveSlots);
      await ref.read(firestoreServiceProvider).saveDoctorProfile(updatedDoctor);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Availability schedule slots saved!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save schedule slots: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final datePrefix = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final next7Days = _getNext7Days();

    return Scaffold(
      backgroundColor: isDark ? AppConstants.backgroundColorDark : AppConstants.backgroundColorLight,
      appBar: AppBar(
        title: const Text('Manage Availability'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _isLoading && _doctorModel == null
          ? const Center(child: CircularProgressIndicator(color: AppConstants.secondaryColor))
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Select Planning Date', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    
                    // Horizontal 7-days selector
                    SizedBox(
                      height: 70,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: 7,
                        itemBuilder: (context, index) {
                          final date = next7Days[index];
                          final isSelected = DateFormat('yyyy-MM-dd').format(date) == DateFormat('yyyy-MM-dd').format(_selectedDate);

                          return Padding(
                            padding: const EdgeInsets.only(right: 12.0),
                            child: ChoiceChip(
                              label: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    DateFormat('E').format(date).toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isSelected ? Colors.white : (isDark ? Colors.white : Colors.black54),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    DateFormat('dd').format(date),
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: isSelected ? Colors.white : (isDark ? Colors.white : Colors.black87),
                                    ),
                                  ),
                                ],
                              ),
                              selected: isSelected,
                              selectedColor: AppConstants.secondaryColor,
                              backgroundColor: isDark ? AppConstants.cardColorDark : Colors.white,
                              onSelected: (val) {
                                if (val) {
                                  setState(() {
                                    _selectedDate = date;
                                  });
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
                    const Divider(height: 40),

                    // Grid slots selection header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text('Availability Intervals (9AM - 9PM)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                        ),
                        TextButton(
                          onPressed: () {
                            // Clear all slots for this specific day
                            setState(() {
                              _currentActiveSlots.removeWhere((slot) => slot.startsWith(datePrefix));
                            });
                          },
                          child: const Text('Clear All', style: TextStyle(color: Colors.red)),
                        )
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Slots Selector Grid view
                    Expanded(
                      child: GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          childAspectRatio: 2.2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                        itemCount: _allPossibleTimeStrings.length,
                        itemBuilder: (context, index) {
                          final timeStr = _allPossibleTimeStrings[index];
                          final slotIso = '${datePrefix}T$timeStr:00';
                          final isSelected = _currentActiveSlots.contains(slotIso);

                          // Parse display time format (AM/PM)
                          final parsedTime = DateFormat('HH:mm').parse(timeStr);
                          final displayTime = DateFormat('hh:mm a').format(parsedTime);

                          // Check if slot has already passed today
                          final isToday = DateFormat('yyyy-MM-dd').format(_selectedDate) == DateFormat('yyyy-MM-dd').format(DateTime.now());
                          bool isPassed = false;
                          if (isToday) {
                            final now = DateTime.now();
                            final slotTime = DateTime(now.year, now.month, now.day, parsedTime.hour, parsedTime.minute);
                            if (slotTime.isBefore(now)) {
                              isPassed = true;
                            }
                          }

                          return ChoiceChip(
                            label: Center(
                              child: Text(
                                displayTime,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected 
                                      ? Colors.white 
                                      : (isPassed ? Colors.grey : (isDark ? Colors.white : Colors.black87)),
                                ),
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: isPassed ? Colors.grey.withOpacity(0.3) : AppConstants.secondaryColor,
                            backgroundColor: isDark ? AppConstants.cardColorDark : Colors.white,
                            onSelected: isPassed ? null : (_) => _toggleSlot(timeStr),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 16),

                    CustomButton(
                      text: 'Save Availability Plan',
                      color: AppConstants.secondaryColor,
                      isLoading: _isLoading,
                      onPressed: _saveSlots,
                    )
                  ],
                ),
              ),
            ),
    );
  }
}
