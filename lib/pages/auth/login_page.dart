import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';

/// Which form is showing inside the single auth card — mirrors the
/// reference `login-screen`'s local `mode` state (login/signup/forgot),
/// switched in place rather than by navigating to a new route.
enum AuthMode { login, signup, forgot }

class LoginPage extends StatelessWidget {
  const LoginPage({super.key, this.initialMode = AuthMode.login});

  final AuthMode initialMode;

  @override
  Widget build(BuildContext context) => _AuthScreen(initialMode: initialMode);
}

class _AuthScreen extends StatefulWidget {
  const _AuthScreen({required this.initialMode});
  final AuthMode initialMode;

  @override
  State<_AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<_AuthScreen> {
  late AuthMode _mode = widget.initialMode;

  final _loginFormKey = GlobalKey<FormState>();
  final _signupFormKey = GlobalKey<FormState>();
  final _forgotFormKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _remember = false;
  bool _agreeTerms = false;

  final _signupNameController = TextEditingController();
  final _signupEmailController = TextEditingController();
  final _signupPhoneController = TextEditingController();
  final _signupDepartmentController = TextEditingController();
  final _signupPasswordController = TextEditingController();
  final _signupConfirmController = TextEditingController();
  bool _signupAgreeTerms = false;

  final _forgotEmailController = TextEditingController();

  bool _obscure = true;
  String? _error;
  String? _notice;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _signupNameController.dispose();
    _signupEmailController.dispose();
    _signupPhoneController.dispose();
    _signupDepartmentController.dispose();
    _signupPasswordController.dispose();
    _signupConfirmController.dispose();
    _forgotEmailController.dispose();
    super.dispose();
  }

  void _goToMode(AuthMode mode) {
    setState(() {
      _error = null;
      _mode = mode;
    });
  }

  Future<void> _handleLogin() async {
    if (!_loginFormKey.currentState!.validate()) return;
    if (!_agreeTerms) {
      setState(() => _error = 'Please agree to the Terms & Conditions and Privacy Policy to continue.');
      return;
    }
    setState(() {
      _error = null;
      _notice = null;
    });
    final auth = context.read<AuthService>();
    final error = await auth.login(
      email: _emailController.text,
      password: _passwordController.text,
      remember: _remember,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
    } else {
      context.go('/dashboard');
    }
  }

  Future<void> _handleSignup() async {
    if (!_signupFormKey.currentState!.validate()) return;
    if (!_signupAgreeTerms) {
      setState(() => _error = 'Please agree to the Terms & Conditions and Privacy Policy to continue.');
      return;
    }
    setState(() {
      _error = null;
      _notice = null;
    });
    final auth = context.read<AuthService>();
    final error = await auth.register(
      fullName: _signupNameController.text,
      email: _signupEmailController.text,
      phone: _signupPhoneController.text,
      password: _signupPasswordController.text,
      department: _signupDepartmentController.text.trim(),
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    _emailController.text = _signupEmailController.text.trim();
    setState(() {
      _signupNameController.clear();
      _signupPhoneController.clear();
      _signupDepartmentController.clear();
      _signupPasswordController.clear();
      _signupConfirmController.clear();
      _signupAgreeTerms = false;
      _notice = 'Account created! Please log in.';
      _mode = AuthMode.login;
    });
  }

  Future<void> _handleForgot() async {
    if (!_forgotFormKey.currentState!.validate()) return;
    setState(() {
      _error = null;
      _notice = null;
    });
    final auth = context.read<AuthService>();
    final error = await auth.resetPassword(_forgotEmailController.text);
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
    } else {
      setState(() {
        _notice = 'Password reset instructions sent to your email.';
        _mode = AuthMode.login;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthService>().busy;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.bg, Color(0xFFFFF3CC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  boxShadow: AppShadows.medium,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildBrand(),
                    const SizedBox(height: 24),
                    if (_notice != null) ...[
                      _NoticeBanner(text: _notice!),
                      const SizedBox(height: 16),
                    ],
                    if (_mode == AuthMode.login) _buildLoginForm(busy),
                    if (_mode == AuthMode.signup) _buildSignupForm(busy),
                    if (_mode == AuthMode.forgot) _buildForgotForm(busy),
                    const SizedBox(height: 24),
                    const _AccessFooter(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBrand() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.directions_car, color: AppColors.accent, size: 26),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: const TextSpan(
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primary),
                  children: [
                    TextSpan(text: 'GSU'),
                    TextSpan(text: '.Go', style: TextStyle(color: AppColors.accentDark)),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Passenger Transportation Portal',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLoginForm(bool busy) {
    return Form(
      key: _loginFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: 'University ID / Email',
            controller: _emailController,
            hintText: 'you@gsu.edu.ph',
            prefixIcon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Password',
            controller: _passwordController,
            hintText: '••••••••',
            prefixIcon: Icons.lock_outline,
            obscureText: _obscure,
            validator: (v) => (v == null || v.length < 6) ? 'Minimum 6 characters' : null,
            suffixIcon: IconButton(
              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _CompactCheckboxLabel(
                value: _remember,
                label: 'Remember Me',
                onChanged: (v) => setState(() => _remember = v),
              ),
              TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 0)),
                onPressed: () => _goToMode(AuthMode.forgot),
                child: const Text('Forgot Password?', style: TextStyle(fontSize: 13)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_error != null) ...[
            _ErrorBanner(text: _error!),
            const SizedBox(height: 16),
          ],
          PrimaryButton(label: busy ? 'Logging in...' : 'Log In', loading: busy, onPressed: _handleLogin),
          const SizedBox(height: 16),
          _TermsCheckbox(
            value: _agreeTerms,
            onChanged: (v) => setState(() => _agreeTerms = v),
          ),
          const SizedBox(height: 16),
          _SwitchModeLine(
            question: "Don't have an account?",
            actionLabel: 'Sign Up',
            onTap: () => _goToMode(AuthMode.signup),
          ),
        ],
      ),
    );
  }

  Widget _buildSignupForm(bool busy) {
    return Form(
      key: _signupFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: 'Full Name',
            controller: _signupNameController,
            hintText: 'Juan Dela Cruz',
            prefixIcon: Icons.person_outline,
            validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your full name' : null,
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'University ID / Email',
            controller: _signupEmailController,
            hintText: 'you@gsu.edu.ph',
            prefixIcon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Phone Number',
            controller: _signupPhoneController,
            hintText: '+63 9XX XXX XXXX',
            prefixIcon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            validator: (v) => (v == null || v.trim().length < 7) ? 'Enter a valid phone number' : null,
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Department',
            controller: _signupDepartmentController,
            hintText: 'e.g. College of Engineering',
            prefixIcon: Icons.apartment_outlined,
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your department' : null,
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Password',
            controller: _signupPasswordController,
            hintText: 'At least 8 characters',
            prefixIcon: Icons.lock_outline,
            obscureText: _obscure,
            validator: (v) => (v == null || v.length < 8) ? 'Password must be at least 8 characters' : null,
            suffixIcon: IconButton(
              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Confirm Password',
            controller: _signupConfirmController,
            hintText: 'Re-enter your password',
            prefixIcon: Icons.lock_outline,
            obscureText: _obscure,
            validator: (v) => (v != _signupPasswordController.text) ? 'Passwords do not match' : null,
          ),
          const SizedBox(height: 8),
          if (_error != null) ...[
            _ErrorBanner(text: _error!),
            const SizedBox(height: 16),
          ],
          PrimaryButton(label: busy ? 'Creating account...' : 'Sign Up', loading: busy, onPressed: _handleSignup),
          const SizedBox(height: 16),
          _TermsCheckbox(
            value: _signupAgreeTerms,
            onChanged: (v) => setState(() => _signupAgreeTerms = v),
          ),
          const SizedBox(height: 16),
          _SwitchModeLine(
            question: 'Already have an account?',
            actionLabel: 'Log In',
            onTap: () => _goToMode(AuthMode.login),
          ),
        ],
      ),
    );
  }

  Widget _buildForgotForm(bool busy) {
    return Form(
      key: _forgotFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            "Enter your account email and we'll send you reset instructions.",
            style: TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
          const SizedBox(height: 18),
          AppTextField(
            label: 'Email',
            controller: _forgotEmailController,
            hintText: 'you@gsu.edu.ph',
            prefixIcon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
          ),
          const SizedBox(height: 8),
          if (_error != null) ...[
            _ErrorBanner(text: _error!),
            const SizedBox(height: 16),
          ],
          PrimaryButton(label: busy ? 'Sending...' : 'Send Reset Link', loading: busy, onPressed: _handleForgot),
          const SizedBox(height: 12),
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
            onPressed: () => _goToMode(AuthMode.login),
            child: const Text('← Back to Log In'),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: const Color(0xFFFDECEC), borderRadius: BorderRadius.circular(AppRadii.sm)),
      child: Text(text, style: const TextStyle(color: AppColors.danger, fontSize: 12.5)),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFE4F7EC),
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      child: Text(text, style: const TextStyle(color: AppColors.success, fontSize: 12.5, fontWeight: FontWeight.w600)),
    );
  }
}

class _CompactCheckboxLabel extends StatelessWidget {
  const _CompactCheckboxLabel({required this.value, required this.label, required this.onChanged});
  final bool value;
  final String label;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: Checkbox(
              value: value,
              onChanged: (v) => onChanged(v ?? false),
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              activeColor: AppColors.primary,
            ),
          ),
          const SizedBox(width: 7),
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _TermsCheckbox extends StatelessWidget {
  const _TermsCheckbox({required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: SizedBox(
              width: 18,
              height: 18,
              child: Checkbox(
                value: value,
                onChanged: (v) => onChanged(v ?? false),
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                activeColor: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(fontSize: 12, height: 1.5, color: AppColors.textMuted),
                children: [
                  const TextSpan(text: 'I agree to the '),
                  TextSpan(
                    text: 'Terms & Conditions',
                    style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
                    recognizer: TapGestureRecognizer()..onTap = () => context.push('/terms'),
                  ),
                  const TextSpan(text: ' and '),
                  TextSpan(
                    text: 'Privacy Policy',
                    style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
                    recognizer: TapGestureRecognizer()..onTap = () => context.push('/privacy'),
                  ),
                  const TextSpan(text: '.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitchModeLine extends StatelessWidget {
  const _SwitchModeLine({required this.question, required this.actionLabel, required this.onTap});
  final String question;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(question, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
        TextButton(
          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6), minimumSize: const Size(0, 0)),
          onPressed: onTap,
          child: Text(actionLabel, style: const TextStyle(fontSize: 13)),
        ),
      ],
    );
  }
}

class _AccessFooter extends StatelessWidget {
  const _AccessFooter();

  @override
  Widget build(BuildContext context) {
    return const Text.rich(
      TextSpan(
        style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
        children: [
          TextSpan(text: 'Access: ', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
          TextSpan(text: 'GSU Passengers, Students & Staff only'),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
