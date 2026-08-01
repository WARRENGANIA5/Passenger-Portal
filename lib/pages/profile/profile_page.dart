import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/danger_button.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_page.dart';
import '../../widgets/section_card.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  bool _tripUpdates = true;
  bool _promotions = false;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthService>().currentUser;
    _nameController = TextEditingController(text: user?.fullName ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _addressController = TextEditingController(text: user?.homeAddress ?? '');
    _tripUpdates = user?.notifyTripUpdates ?? true;
    _promotions = user?.notifyPromotions ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthService>();
    final user = auth.currentUser;
    if (user == null) return;
    auth.updateProfile(user.copyWith(
      fullName: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      homeAddress: _addressController.text.trim(),
      notifyTripUpdates: _tripUpdates,
      notifyPromotions: _promotions,
    ));
    setState(() => _saved = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _saved = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().currentUser;
    if (user == null) return const SizedBox.shrink();
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    final identityCard = SectionCard(
      child: Column(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: AppColors.primary,
            child: Text(user.initials, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 14),
          Text(user.fullName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(user.email, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
          const SizedBox(height: 4),
          if (user.passengerIdNumber.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(20)),
              child: Text('ID: ${user.passengerIdNumber}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
            ),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 12),
          DangerButton(
            label: 'Log out',
            icon: Icons.logout,
            onPressed: () {
              context.read<AuthService>().logout();
              context.go('/login');
            },
          ),
        ],
      ),
    );

    final detailsCard = SectionCard(
      title: 'Personal Information',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              label: 'Full name',
              controller: _nameController,
              prefixIcon: Icons.badge_outlined,
              validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your full name' : null,
            ),
            const SizedBox(height: 18),
            AppTextField(
              label: 'Phone number',
              controller: _phoneController,
              prefixIcon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: (v) => (v == null || v.trim().length < 7) ? 'Enter a valid phone number' : null,
            ),
            const SizedBox(height: 18),
            AppTextField(
              label: 'Home address',
              controller: _addressController,
              prefixIcon: Icons.home_outlined,
            ),
            const SizedBox(height: 24),
            const Text('Notification Preferences', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Trip status updates', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
              subtitle: const Text('Vehicle arrival, seat changes, trip confirmations', style: TextStyle(fontSize: 12)),
              value: _tripUpdates,
              activeThumbColor: AppColors.primary,
              onChanged: (v) => setState(() => _tripUpdates = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Promotions & news', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
              subtitle: const Text('Occasional offers and product updates', style: TextStyle(fontSize: 12)),
              value: _promotions,
              activeThumbColor: AppColors.primary,
              onChanged: (v) => setState(() => _promotions = v),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                if (_saved) ...[
                  const Icon(Icons.check_circle, color: AppColors.success, size: 18),
                  const SizedBox(width: 8),
                  const Text('Saved', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w600, fontSize: 13)),
                  const Spacer(),
                ] else
                  const Spacer(),
                PrimaryButton(label: 'Save Changes', expand: false, onPressed: _save),
              ],
            ),
          ],
        ),
      ),
    );

    return ResponsivePage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Profile', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('Manage your personal information and preferences.', style: TextStyle(color: AppColors.textMuted, fontSize: 14)),
          const SizedBox(height: 20),
          if (isWide)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(width: 280, child: identityCard),
                  const SizedBox(width: 16),
                  Expanded(child: detailsCard),
                ],
              ),
            )
          else
            Column(children: [identityCard, const SizedBox(height: 16), detailsCard]),
        ],
      ),
    );
  }
}
