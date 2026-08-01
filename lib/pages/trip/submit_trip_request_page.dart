import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../constants/campuses.dart';
import '../../models/trip_request.dart';
import '../../services/trip_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_page.dart';
import '../../widgets/section_card.dart';

class SubmitTripRequestPage extends StatefulWidget {
  const SubmitTripRequestPage({super.key});

  @override
  State<SubmitTripRequestPage> createState() => _SubmitTripRequestPageState();
}

class _SubmitTripRequestPageState extends State<SubmitTripRequestPage> {
  final _formKey = GlobalKey<FormState>();
  final _pickupOtherController = TextEditingController();
  final _dropoffOtherController = TextEditingController();
  final _notesController = TextEditingController();
  final _passengerController = TextEditingController(text: '1');

  String? _pickup;
  String? _dropoff;
  DateTime? _date;
  TimeOfDay? _time;
  VehicleType _vehicleType = VehicleType.sedan;
  bool _submitted = false;

  @override
  void dispose() {
    _pickupOtherController.dispose();
    _dropoffOtherController.dispose();
    _notesController.dispose();
    _passengerController.dispose();
    super.dispose();
  }

  String? _resolve(String? selection, TextEditingController otherController) {
    if (selection == null) return null;
    if (selection == otherLocationOption) {
      final custom = otherController.text.trim();
      return custom.isEmpty ? null : custom;
    }
    return selection;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(hours: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (picked != null) setState(() => _time = picked);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final pickup = _resolve(_pickup, _pickupOtherController);
    final dropoff = _resolve(_dropoff, _dropoffOtherController);
    if (pickup == null || dropoff == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please specify both a pickup and a drop-off location.')),
      );
      return;
    }
    if (_date == null || _time == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose a date and time.')),
      );
      return;
    }

    final scheduledAt = DateTime(_date!.year, _date!.month, _date!.day, _time!.hour, _time!.minute);
    context.read<TripService>().submit(
          pickup: pickup,
          dropoff: dropoff,
          scheduledAt: scheduledAt,
          passengerCount: int.tryParse(_passengerController.text) ?? 1,
          vehicleType: _vehicleType,
          notes: _notesController.text.trim(),
        );

    setState(() => _submitted = true);
    _pickupOtherController.clear();
    _dropoffOtherController.clear();
    _notesController.clear();
    _passengerController.text = '1';
    setState(() {
      _pickup = null;
      _dropoff = null;
      _date = null;
      _time = null;
      _vehicleType = VehicleType.sedan;
    });
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = _date == null ? 'Select date' : DateFormat('MMM d, y').format(_date!);
    final timeLabel = _time == null ? 'Select time' : _time!.format(context);

    return ResponsivePage(
      maxWidth: 760,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Submit a Trip Request', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text(
            'Fill in your pickup and drop-off details to request a ride.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 14),
          ),
          const SizedBox(height: 24),
          if (_submitted)
            Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: AppColors.success),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Trip request submitted! You can track its status from the Dashboard.',
                      style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ),
                  TextButton(onPressed: () => context.go('/dashboard'), child: const Text('View Dashboard')),
                ],
              ),
            ),
          SectionCard(
            title: 'Trip Details',
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _CampusLocationField(
                    label: 'Pickup location',
                    icon: Icons.trip_origin,
                    value: _pickup,
                    otherController: _pickupOtherController,
                    onChanged: (v) => setState(() => _pickup = v),
                    validator: (v) => v == null ? 'Select a pickup location' : null,
                  ),
                  const SizedBox(height: 18),
                  _CampusLocationField(
                    label: 'Drop-off location',
                    icon: Icons.location_on_outlined,
                    value: _dropoff,
                    otherController: _dropoffOtherController,
                    onChanged: (v) => setState(() => _dropoff = v),
                    validator: (v) => v == null ? 'Select a drop-off location' : null,
                  ),
                  const SizedBox(height: 18),
                  LayoutBuilder(builder: (context, constraints) {
                    final stacked = constraints.maxWidth < 480;
                    final dateField = _PickerField(label: 'Date', value: dateLabel, icon: Icons.calendar_today_outlined, onTap: _pickDate);
                    final timeField = _PickerField(label: 'Time', value: timeLabel, icon: Icons.access_time, onTap: _pickTime);
                    if (stacked) {
                      return Column(children: [dateField, const SizedBox(height: 18), timeField]);
                    }
                    return Row(
                      children: [
                        Expanded(child: dateField),
                        const SizedBox(width: 16),
                        Expanded(child: timeField),
                      ],
                    );
                  }),
                  const SizedBox(height: 18),
                  LayoutBuilder(builder: (context, constraints) {
                    final stacked = constraints.maxWidth < 480;
                    final passengers = AppTextField(
                      label: 'Number of passengers',
                      controller: _passengerController,
                      hintText: '1',
                      prefixIcon: Icons.people_outline,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        if (n == null || n < 1 || n > 12) return 'Enter 1-12 passengers';
                        return null;
                      },
                    );
                    final vehicleDropdown = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Vehicle type',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<VehicleType>(
                          initialValue: _vehicleType,
                          items: VehicleType.values
                              .map((v) => DropdownMenuItem(value: v, child: Text(v.label)))
                              .toList(),
                          onChanged: (v) => setState(() => _vehicleType = v ?? _vehicleType),
                        ),
                      ],
                    );
                    if (stacked) {
                      return Column(children: [passengers, const SizedBox(height: 18), vehicleDropdown]);
                    }
                    return Row(
                      children: [
                        Expanded(child: passengers),
                        const SizedBox(width: 16),
                        Expanded(child: vehicleDropdown),
                      ],
                    );
                  }),
                  const SizedBox(height: 18),
                  AppTextField(
                    label: 'Additional notes (optional)',
                    controller: _notesController,
                    hintText: 'e.g. Traveling with luggage, wheelchair access needed',
                    prefixIcon: Icons.notes_outlined,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 28),
                  PrimaryButton(label: 'Submit Trip Request', icon: Icons.send_outlined, onPressed: _submit),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CampusLocationField extends StatelessWidget {
  const _CampusLocationField({
    required this.label,
    required this.icon,
    required this.value,
    required this.otherController,
    required this.onChanged,
    this.validator,
  });

  final String label;
  final IconData icon;
  final String? value;
  final TextEditingController otherController;
  final ValueChanged<String?> onChanged;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: value,
          validator: validator,
          decoration: InputDecoration(
            hintText: 'Select a campus or other location',
            prefixIcon: Icon(icon, size: 20),
          ),
          items: [
            ...gsuCampuses.map((c) => DropdownMenuItem(value: c, child: Text(c))),
            const DropdownMenuItem(value: otherLocationOption, child: Text(otherLocationOption)),
          ],
          onChanged: onChanged,
        ),
        if (value == otherLocationOption) ...[
          const SizedBox(height: 12),
          AppTextField(
            label: 'Specify location',
            controller: otherController,
            hintText: 'e.g. Jordan Wharf, Guimaras',
            prefixIcon: Icons.edit_location_alt_outlined,
          ),
        ],
      ],
    );
  }
}

class _PickerField extends StatelessWidget {
  const _PickerField({required this.label, required this.value, required this.icon, required this.onTap});
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(AppRadii.sm),
              border: Border.all(color: AppColors.border, width: 1.5),
            ),
            child: Row(
              children: [
                Icon(icon, size: 20, color: AppColors.textMuted),
                const SizedBox(width: 10),
                Text(value, style: const TextStyle(fontSize: 14)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
