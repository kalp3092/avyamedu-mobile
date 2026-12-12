import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants.dart';
import '../l10n/generated/app_localizations.dart';

// Mirrors https://avyamlabs.com/privacy-policy/ (last updated 04-Oct-2026).
// If the hosted policy changes, update the text below to match.
const _policyUrl = 'https://avyamlabs.com/privacy-policy/';
const _policyUpdated = 'Avyam Education · Last updated: 04-Oct-2026';

enum _T { p, h, bullet, kv }

class _Item {
  final _T type;
  final String text;
  final String? label;
  const _Item(this.type, this.text, [this.label]);
}

const _policy = <_Item>[
  _Item(_T.p, 'Avyam Education ("the App", "we", "us") is a school management app provided by Avyam Labs, Gujarat, India. It helps schools and institutes record and share student attendance, test results, homework, study material and leave requests with teachers, students and parents.'),
  _Item(_T.h, '1. Who is responsible for your data'),
  _Item(_T.p, 'The school or institute that registers you in the App ("the Institution / the Organization") decides what student data is entered and why. We provide the App and process that data on the Institution\'s behalf. For data we collect directly (such as app diagnostics), we are responsible for it ourselves. For questions about a student\'s records, please also contact the Institution.'),
  _Item(_T.h, '2. Information we collect'),
  _Item(_T.kv, 'Name, class/grade, section, roll number, date of birth, profile photo, attendance records, test and exam results, homework assignments and submissions, leave requests', 'Students'),
  _Item(_T.kv, 'Name, relationship to student, mobile number, email address, leave requests submitted on a student\'s behalf', 'Parents / guardians'),
  _Item(_T.kv, 'Name, mobile number or email, role, classes handled, attendance marked, marks entered, study material and homework uploaded', 'Teachers / staff'),
  _Item(_T.kv, 'Device model, operating system, app version, IP address, crash logs and basic usage data, used to keep the App working and secure', 'All users (technical)'),
  _Item(_T.p, 'We do not collect your precise location, contacts, microphone recordings or SMS messages. The App asks for camera/file access only when you choose to upload a file.'),
  _Item(_T.h, '3. How we use information'),
  _Item(_T.bullet, 'To create and manage accounts and let each user see only what their role allows'),
  _Item(_T.bullet, 'To record and display attendance, results, homework, study material and leave requests'),
  _Item(_T.bullet, 'To send notifications such as absence alerts, new homework and result announcements'),
  _Item(_T.bullet, 'To provide support, fix bugs, and keep the App secure'),
  _Item(_T.bullet, 'To comply with legal obligations'),
  _Item(_T.p, 'We do not use student data for advertising, profiling, or behavioural tracking, and we do not sell personal data.'),
  _Item(_T.h, '4. Who can see the data'),
  _Item(_T.bullet, 'Students see their own records.'),
  _Item(_T.bullet, 'Parents see only the records of their own child.'),
  _Item(_T.bullet, 'Teachers see only the classes and students assigned to them.'),
  _Item(_T.bullet, 'Institution administrators can see records for their own Institution.'),
  _Item(_T.bullet, 'Data from one Institution is not visible to another Institution.'),
  _Item(_T.h, '5. Children\'s privacy'),
  _Item(_T.p, 'Many users of the App are under 18. The Institution is responsible for obtaining verifiable consent from a parent or guardian before a child\'s data is entered in the App. We do not show advertisements to children, do not track or monitor children\'s behaviour for commercial purposes, and do not allow children\'s data to be used for targeted marketing. A parent or guardian may contact us or the Institution at any time to review, correct or delete their child\'s data.'),
  _Item(_T.h, '6. Sharing of information'),
  _Item(_T.p, 'We share data only with:'),
  _Item(_T.bullet, 'The student\'s own Institution and its authorised users;'),
  _Item(_T.bullet, 'Service providers that help us run the App, such as Firebase / Google Cloud (hosting, authentication, push notifications, crash reporting). They process data only on our instructions and under their own privacy terms: https://firebase.google.com/support/privacy;'),
  _Item(_T.bullet, 'Authorities, where required by law or a valid legal order.'),
  _Item(_T.p, 'The App does not contain third-party advertising.'),
  _Item(_T.h, '7. Data storage and security'),
  _Item(_T.p, 'Data is transmitted over encrypted (HTTPS/TLS) connections and stored on secured servers located in India/Asia. Access is protected by login and role-based permissions. No system is completely secure, but we take reasonable safeguards to protect your information, and we will notify affected users and authorities where the law requires.'),
  _Item(_T.h, '8. Data retention'),
  _Item(_T.p, 'We keep data while the Institution\'s account is active. When a student leaves or the Institution closes its account, data is deleted or anonymised within 90 days, unless the law requires us to keep it longer. Backups are removed within 30 days after that.'),
  _Item(_T.h, '9. Your rights and account deletion'),
  _Item(_T.p, 'You may ask to access, correct, update or delete your personal data, or withdraw consent, as permitted under the Digital Personal Data Protection Act, 2023 and other applicable laws.'),
  _Item(_T.bullet, 'In the App: Settings > Delete Account'),
  _Item(_T.bullet, 'By email: contact@avyamlabs.com, with the subject "Delete my data". Please mention the user\'s name, Institution, and registered mobile number or email so we can verify the request.'),
  _Item(_T.p, 'We respond within 30 days. Some records may need to be kept if required by law or by the Institution\'s legal obligations.'),
  _Item(_T.h, '10. Grievance officer'),
  _Item(_T.p, 'Name: Kalp Panchal\nEmail: panchal_kalp@avyamlabs.com\nAddress: Gujarat, India\nWe aim to acknowledge complaints within 72 hours and resolve them within 30 days.'),
  _Item(_T.h, '11. Changes to this policy'),
  _Item(_T.p, 'We may update this policy from time to time. The latest version will always be on this page with a new "Last updated" date. For significant changes we will notify users in the App.'),
  _Item(_T.h, '12. Contact us'),
  _Item(_T.p, 'Avyam Labs\nEmail: contact@avyamlabs.com\nAddress: Gujarat, India'),
];

Future<void> showPrivacyPolicyDialog(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  final height = MediaQuery.of(context).size.height;

  TextStyle body(double size, {FontWeight w = FontWeight.w500, Color? color}) =>
      GoogleFonts.inter(textStyle: TextStyle(fontSize: size, fontWeight: w, color: color ?? AppConstants.onSurfaceVariant, height: 1.45));

  Widget item(_Item i) {
    switch (i.type) {
      case _T.h:
        return Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 6),
          child: Text(i.text, style: body(13.5, w: FontWeight.w800, color: AppConstants.onSurface)),
        );
      case _T.bullet:
        return Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('•  ', style: body(12)),
              Expanded(child: Text(i.text, style: body(12))),
            ],
          ),
        );
      case _T.kv:
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(i.label ?? '', style: body(12, w: FontWeight.w800, color: AppConstants.onSurface)),
              Text(i.text, style: body(12)),
            ],
          ),
        );
      case _T.p:
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(i.text, style: body(12)),
        );
    }
  }

  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: AppConstants.surfaceContainerLowest,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: height * 0.85),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.applyPrivacyPolicyLink, style: body(16, w: FontWeight.w800, color: AppConstants.onSurface)),
                        Text(_policyUpdated, style: body(10.5, w: FontWeight.w600, color: AppConstants.outline)),
                      ],
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: _policy.map(item).toList()),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () async {
                      final uri = Uri.parse(_policyUrl);
                      try {
                        if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
                      } catch (_) {}
                    },
                    child: Text(l10n.privacyPolicyOpenFull, style: body(12, w: FontWeight.w700, color: AppConstants.primary)),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(l10n.privacyPolicyClose, style: body(13, w: FontWeight.w800, color: AppConstants.primary)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
