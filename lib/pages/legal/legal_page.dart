import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../theme/app_theme.dart';
import '../../widgets/responsive_page.dart';

class LegalSection {
  const LegalSection(this.heading, this.body);
  final String heading;
  final String body;
}

/// Shared layout for the Terms & Conditions and Privacy Policy pages.
///
/// The section content below is generic placeholder copy for this demo
/// build — it has not been reviewed by GSU's legal office and must be
/// replaced with approved, official text before this app is used in
/// production.
class LegalPage extends StatelessWidget {
  const LegalPage({super.key, required this.title, required this.updatedLabel, required this.sections});

  final String title;
  final String updatedLabel;
  final List<LegalSection> sections;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop() ? context.pop() : context.go('/login'),
        ),
        title: Text(title),
      ),
      body: ResponsivePage(
        maxWidth: 820,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.primary)),
            const SizedBox(height: 4),
            Text(updatedLabel, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadii.sm),
              ),
              child: const Text(
                'Placeholder content for this demo build — not yet reviewed by GSU\'s legal office. '
                'Replace with official, approved text before production use.',
                style: TextStyle(fontSize: 12.5, color: AppColors.text, fontStyle: FontStyle.italic),
              ),
            ),
            const SizedBox(height: 24),
            for (final section in sections) ...[
              Text(section.heading, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.primary)),
              const SizedBox(height: 6),
              Text(section.body, style: const TextStyle(fontSize: 14, height: 1.5, color: AppColors.text)),
              const SizedBox(height: 20),
            ],
          ],
        ),
      ),
    );
  }
}
