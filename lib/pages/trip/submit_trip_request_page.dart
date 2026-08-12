import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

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
  final _departmentController = TextEditingController();
  final _requisitionerController = TextEditingController();
  final _positionController = TextEditingController();
  final _contactController = TextEditingController();
  final _passengerController = TextEditingController(text: '1');
  final _placeController = TextEditingController();
  final _purposeController = TextEditingController();

  DateTime? _date;
  TimeOfDay? _time;
  bool _submitted = false;
  bool _submitting = false;

  @override
  void dispose() {
    _departmentController.dispose();
    _requisitionerController.dispose();
    _positionController.dispose();
    _contactController.dispose();
    _passengerController.dispose();
    _placeController.dispose();
    _purposeController.dispose();
    super.dispose();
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_date == null || _time == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose a date and time.')),
      );
      return;
    }

    final scheduledAt = DateTime(_date!.year, _date!.month, _date!.day, _time!.hour, _time!.minute);
    if (scheduledAt.isBefore(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose a date and time in the future.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await context.read<TripService>().submit(
            department: _departmentController.text.trim(),
            requisitionerName: _requisitionerController.text.trim(),
            positionDesignation: _positionController.text.trim(),
            contactNumber: _contactController.text.trim(),
            passengerCount: int.tryParse(_passengerController.text) ?? 1,
            placeToVisit: _placeController.text.trim(),
            purpose: _purposeController.text.trim(),
            scheduledAt: scheduledAt,
          );
      if (!mounted) return;

      setState(() {
        _submitting = false;
        _submitted = true;
      });
      _positionController.clear();
      _passengerController.text = '1';
      _placeController.clear();
      _purposeController.clear();
      setState(() {
        _date = null;
        _time = null;
      });
      // This page's route stays alive across tab switches (StatefulShellRoute
      // keeps each branch mounted), so without this the success banner would
      // otherwise linger indefinitely and reappear stale on a later visit.
      Future.delayed(const Duration(seconds: 6), () {
        if (mounted) setState(() => _submitted = false);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not submit trip request: $e')),
      );
    }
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
          const Text('Service Vehicle Request', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text(
            'Fill in the details below to request a service vehicle.',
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
            title: 'Vehicle Request Details',
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    label: 'Department/Office',
                    controller: _departmentController,
                    hintText: 'e.g. College of Engineering',
                    prefixIcon: Icons.apartment_outlined,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your department/office' : null,
                  ),
                  const SizedBox(height: 18),
                  AppTextField(
                    label: 'Name of Requisitioner',
                    controller: _requisitionerController,
                    hintText: 'Full name',
                    prefixIcon: Icons.person_outline,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter the requisitioner\'s name' : null,
                  ),
                  const SizedBox(height: 18),
                  AppTextField(
                    label: 'Position/Designation',
                    controller: _positionController,
                    hintText: 'e.g. Administrative Officer II',
                    prefixIcon: Icons.badge_outlined,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter the position and designation' : null,
                  ),
                  const SizedBox(height: 18),
                  AppTextField(
                    label: 'Contact Number',
                    controller: _contactController,
                    hintText: 'e.g. 09171234567',
                    prefixIcon: Icons.call_outlined,
                    keyboardType: TextInputType.phone,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a contact number' : null,
                  ),
                  const SizedBox(height: 18),
                  AppTextField(
                    label: 'Estimated Number of Passengers',
                    controller: _passengerController,
                    hintText: '1',
                    prefixIcon: Icons.people_outline,
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      if (n == null || n < 1 || n > 60) return 'Enter 1-60 passengers';
                      return null;
                    },
                  ),
                  const SizedBox(height: 18),
                  AppTextField(
                    label: 'Place to be visited',
                    controller: _placeController,
                    hintText: 'e.g. Guimaras Provincial Capitol',
                    prefixIcon: Icons.location_on_outlined,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter the place to be visited' : null,
                  ),
                  const SizedBox(height: 18),
                  AppTextField(
                    label: 'Purpose',
                    controller: _purposeController,
                    hintText: 'e.g. Official travel for the Extension Program',
                    prefixIcon: Icons.notes_outlined,
                    maxLines: 3,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter the purpose of travel' : null,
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
                  const SizedBox(height: 28),
                  PrimaryButton(label: 'Submit Service Vehicle Request', icon: Icons.send_outlined, loading: _submitting, onPressed: _submit),
                ],
              ),
            ),
          ),
        ],
      ),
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
