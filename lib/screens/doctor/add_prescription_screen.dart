import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../constants/app_constants.dart';
import '../../models/appointment_model.dart';
import '../../providers/appointment_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class AddPrescriptionScreen extends ConsumerStatefulWidget {
  final AppointmentModel appointment;

  const AddPrescriptionScreen({
    super.key,
    required this.appointment,
  });

  @override
  ConsumerState<AddPrescriptionScreen> createState() => _AddPrescriptionScreenState();
}

class _AddPrescriptionScreenState extends ConsumerState<AddPrescriptionScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Single row items
  final _medicineController = TextEditingController();
  final _dosageController = TextEditingController();
  final _durationController = TextEditingController();
  
  // Notes / recommendations
  final _notesController = TextEditingController();

  final List<Map<String, String>> _addedMedicines = [];
  bool _isLoading = false;

  @override
  void dispose() {
    _medicineController.dispose();
    _dosageController.dispose();
    _durationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _addMedicineRow() {
    if (_medicineController.text.trim().isEmpty) return;
    setState(() {
      _addedMedicines.add({
        'name': _medicineController.text.trim(),
        'dosage': _dosageController.text.trim().isNotEmpty ? _dosageController.text.trim() : '1-0-1',
        'duration': _durationController.text.trim().isNotEmpty ? _durationController.text.trim() : '5 Days',
      });
      _medicineController.clear();
      _dosageController.clear();
      _durationController.clear();
    });
  }

  Future<void> _handleSubmitPrescription() async {
    if (_addedMedicines.isEmpty && _notesController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one medicine or prescription note.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      // Compile prescription details into a text report string
      final buffer = StringBuffer();
      buffer.writeln("RECOMMENDED TREATMENT PLAN:");
      for (var med in _addedMedicines) {
        buffer.writeln("- ${med['name']} (${med['dosage']} for ${med['duration']})");
      }
      if (_notesController.text.trim().isNotEmpty) {
        buffer.writeln("\nDOCTOR NOTES:\n${_notesController.text.trim()}");
      }

      final reportString = buffer.toString();

      // Save to Firestore and mark appointment completed
      await ref.read(appointmentBookingControllerProvider.notifier).submitPrescription(
            widget.appointment.appointmentId,
            reportString,
          );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Prescription uploaded and consultation completed!')),
      );
      Navigator.pop(context); // Go back to dashboard
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error uploading prescription: $e')),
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

    return Scaffold(
      backgroundColor: isDark ? AppConstants.backgroundColorDark : AppConstants.backgroundColorLight,
      appBar: AppBar(
        title: const Text('Add Prescription'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header block
                Text(
                  'Patient: ${widget.appointment.patientName}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Reason for visit: "${widget.appointment.reasonForVisit}"',
                  style: TextStyle(fontSize: 13, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                ),
                const Divider(height: 32),

                // Medicines input fields
                const Text('Recommend Medicines', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: CustomTextField(
                        controller: _medicineController,
                        labelText: 'Medicine Name',
                        hintText: 'e.g. Panadol',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: CustomTextField(
                        controller: _dosageController,
                        labelText: 'Dosage',
                        hintText: '1-0-1',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: CustomTextField(
                        controller: _durationController,
                        labelText: 'Days',
                        hintText: '5 Days',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    onPressed: _addMedicineRow,
                    style: ElevatedButton.styleFrom(backgroundColor: AppConstants.secondaryColor),
                    icon: const Icon(Icons.add, color: Colors.white, size: 16),
                    label: const Text('Add Rx Item', style: TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                ),
                const SizedBox(height: 20),

                // List of added medicines
                if (_addedMedicines.isNotEmpty) ...[
                  const Text('Added Rx Items:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 6),
                  Container(
                    decoration: BoxDecoration(
                      color: isDark ? AppConstants.cardColorDark : Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.withOpacity(0.3)),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _addedMedicines.length,
                      separatorBuilder: (context, index) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = _addedMedicines[index];
                        return ListTile(
                          title: Text(item['name']!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          subtitle: Text('Dosage: ${item['dosage']} • Duration: ${item['duration']}', style: const TextStyle(fontSize: 12)),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                            onPressed: () {
                              setState(() {
                                _addedMedicines.removeAt(index);
                              });
                            },
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Additional notes and recommendations
                const Text('Doctor Notes & Recommendations', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  maxLines: 4,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    hintText: 'Enter specific dietary constraints, rest limits, or follow-up schedules...',
                    hintStyle: const TextStyle(color: Colors.grey),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppConstants.borderRadius),
                      borderSide: BorderSide(color: isDark ? Colors.grey[700]! : Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppConstants.borderRadius),
                      borderSide: const BorderSide(color: AppConstants.secondaryColor, width: 2),
                    ),
                    filled: true,
                    fillColor: isDark ? AppConstants.cardColorDark : Colors.white,
                  ),
                ),
                const SizedBox(height: 32),

                CustomButton(
                  text: 'Upload & Complete Consultation',
                  color: AppConstants.secondaryColor,
                  isLoading: _isLoading,
                  onPressed: _handleSubmitPrescription,
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
