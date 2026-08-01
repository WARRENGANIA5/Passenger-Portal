import 'package:flutter/material.dart';

import 'login_page.dart';

/// Direct-link entry point for signup — renders the same single auth card
/// as [LoginPage], just opened in Sign Up mode instead of Log In.
class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});

  @override
  Widget build(BuildContext context) => const LoginPage(initialMode: AuthMode.signup);
}
