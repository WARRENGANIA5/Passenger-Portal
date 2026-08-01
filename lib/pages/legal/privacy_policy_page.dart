import 'package:flutter/material.dart';

import 'legal_page.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const LegalPage(
      title: 'Privacy Policy',
      updatedLabel: 'Last updated: Draft — not yet published',
      sections: [
        LegalSection(
          '1. Information We Collect',
          'We collect information you provide directly, such as your name, email address, phone number, home '
              'address, and trip request details (pickup/drop-off location, schedule, passenger count).',
        ),
        LegalSection(
          '2. How We Use Your Information',
          'Your information is used to process trip requests, assign seats, coordinate with drivers, and send you '
              'notifications about your trips.',
        ),
        LegalSection(
          '3. Location & Vehicle Tracking Data',
          'Vehicle location data is used to power the live Track Vehicle map so you can see estimated arrival '
              'times. Passenger location is not continuously tracked by this portal.',
        ),
        LegalSection(
          '4. Data Sharing',
          'Your trip and profile information may be shared with GSU Transportation & Fleet Management staff and '
              'assigned drivers as needed to fulfill your trip requests. We do not sell your personal information.',
        ),
        LegalSection(
          '5. Data Security',
          'We apply reasonable safeguards to protect your information from unauthorized access, alteration, or '
              'disclosure.',
        ),
        LegalSection(
          '6. Your Rights',
          'You may review and update your profile information at any time from the Profile page, and may request '
              'account deletion by contacting the Transportation & Fleet Management office.',
        ),
        LegalSection(
          '7. Contact Us',
          'Questions about this Privacy Policy can be directed to the GSU Transportation & Fleet Management office.',
        ),
      ],
    );
  }
}
