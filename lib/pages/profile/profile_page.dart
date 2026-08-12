import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/danger_button.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_page.dart';
import '../../widgets/section_card.dart';

// Just to reject obviously wrong files early.
const _maxPhotoSourceBytes = 10 * 1024 * 1024;
// Square px — kept small so the data URL fits comfortably in a Firestore doc.
const _photoDimension = 200;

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
  bool _saved = false;
  bool _saving = false;
  bool _photoSaving = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthService>().currentUser;
    _nameController = TextEditingController(text: user?.fullName ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _addressController = TextEditingController(text: user?.homeAddress ?? '');
    _tripUpdates = user?.notifyTripUpdates ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthService>();
    final user = auth.currentUser;
    if (user == null) return;
    setState(() => _saving = true);
    try {
      await auth.updateProfile(user.copyWith(
        fullName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        homeAddress: _addressController.text.trim(),
        notifyTripUpdates: _tripUpdates,
      ));
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saved = true;
      });
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) setState(() => _saved = false);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save profile: $e')));
    }
  }

  // Resizes/compresses the picked image client-side into a small square JPEG
  // data URL, since there's no Firebase Storage bucket configured — the
  // photo is stored directly on the user's Firestore doc instead. Mirrors
  // the equivalent canvas-based crop in the admin web dashboard's Profile
  // page.
  Future<void> _pickPhoto() async {
    final authService = context.read<AuthService>();
    final XFile? file;
    try {
      file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2000, maxHeight: 2000);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not open the photo picker: $e')));
      return;
    }
    if (file == null) return;

    final bytes = await file.readAsBytes();
    if (bytes.length > _maxPhotoSourceBytes) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That image is too large. Please choose one under 10MB.')),
      );
      return;
    }

    setState(() => _photoSaving = true);
    try {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) throw Exception('That file is not a readable image.');

      final side = decoded.width < decoded.height ? decoded.width : decoded.height;
      final cropped = img.copyCrop(
        decoded,
        x: (decoded.width - side) ~/ 2,
        y: (decoded.height - side) ~/ 2,
        width: side,
        height: side,
      );
      final square = img.copyResize(cropped, width: _photoDimension, height: _photoDimension);
      final jpg = img.encodeJpg(square, quality: 80);
      final dataUrl = 'data:image/jpeg;base64,${base64Encode(jpg)}';

      await authService.updateProfilePhoto(dataUrl);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile picture updated.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update profile picture: $e')));
    } finally {
      if (mounted) setState(() => _photoSaving = false);
    }
  }

  Future<void> _logout() async {
    // Must await signOut() before navigating — AuthService.currentUser is
    // only cleared once Firebase's auth-state listener fires, so navigating
    // to /login immediately (while still "logged in" as far as go_router's
    // redirect logic is concerned) bounces straight back to /dashboard for a
    // moment before the listener catches up.
    await context.read<AuthService>().logout();
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().currentUser;
    if (user == null) return const SizedBox.shrink();
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    final identityCard = SectionCard(
      child: Column(
        children: [
          GestureDetector(
            onTap: _photoSaving ? null : _pickPhoto,
            child: Tooltip(
              message: 'Change profile picture',
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: AppColors.primary,
                    backgroundImage: user.photoURL.isNotEmpty
                        ? MemoryImage(base64Decode(user.photoURL.split(',').last))
                        : null,
                    child: user.photoURL.isEmpty
                        ? Text(user.initials, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800))
                        : null,
                  ),
                  Positioned(
                    bottom: -2,
                    right: -2,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: _photoSaving
                          ? const Padding(
                              padding: EdgeInsets.all(5),
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.camera_alt, size: 13, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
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
            onPressed: _logout,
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
                PrimaryButton(label: 'Save Changes', expand: false, loading: _saving, onPressed: _save),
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
