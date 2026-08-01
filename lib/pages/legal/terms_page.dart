import 'package:flutter/material.dart';

import 'legal_page.dart';

class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const LegalPage(
      title: 'Terms & Conditions',
      updatedLabel: 'Last updated: Draft — not yet published',
      sections: [
        LegalSection(
          '1. Acceptance of Terms',
          'By creating an account or using the GSU Transportation & Fleet Management passenger portal, '
              'you agree to be bound by these Terms & Conditions. If you do not agree, please do not use the portal.',
        ),
        LegalSection(
          '2. Eligibility',
          'This portal is intended for use by students, faculty, and staff of Guimaras State University across '
              'the Main, Baterna, and Mosqueda campuses.',
        ),
        LegalSection(
          '3. Trip Requests & Vehicle Tracking',
          'Trip requests submitted through the portal are subject to vehicle availability and driver assignment. '
              'Live vehicle locations are shared to help you plan around pickup and arrival times and are not a '
              'guarantee of exact arrival time.',
        ),
        LegalSection(
          '4. User Responsibilities',
          'You are responsible for providing accurate trip and profile information, and for conducting yourself '
              'safely while boarding, riding, and alighting from university vehicles.',
        ),
        LegalSection(
          '5. Limitation of Liability',
          'The university and portal operators are not liable for delays, schedule changes, or losses arising from '
              'use of this portal, except as required by applicable law.',
        ),
        LegalSection(
          '6. Changes to These Terms',
          'These Terms may be updated from time to time. Continued use of the portal after changes take effect '
              'constitutes acceptance of the revised Terms.',
        ),
        LegalSection(
          '7. Contact Us',
          'Questions about these Terms can be directed to the GSU Transportation & Fleet Management office.',
        ),
      ],
    );
  }
}
