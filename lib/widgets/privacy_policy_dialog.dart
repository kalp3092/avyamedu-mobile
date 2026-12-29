import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants.dart';
import '../l10n/generated/app_localizations.dart';

// Mirrors https://avyamlabs.com/privacy-policy/ (last updated 04-Oct-2026).
// If the hosted policy changes, update the text below to match.
const _policyUrl = 'https://avyamlabs.com/privacy-policy/';
const _policyUpdatedEn = 'Avyam Education · Last updated: 04-Oct-2026';
const _policyUpdatedGu = 'અવ્યમ એજ્યુકેશન · છેલ્લું અપડેટ: 04-ઓક્ટો-2026';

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

const _policyGu = <_Item>[
  _Item(_T.p, 'અવ્યમ એજ્યુકેશન ("એપ", "અમે", "અમને") એ અવ્યમ લેબ્સ, ગુજરાત, ભારત દ્વારા પ્રદાન કરવામાં આવતી શાળા સંચાલન એપ છે. તે શાળાઓ અને સંસ્થાઓને વિદ્યાર્થીઓની હાજરી, કસોટીના પરિણામો, ગૃહકાર્ય, અભ્યાસ સાહિત્ય અને રજાની વિનંતીઓ શિક્ષકો, વિદ્યાર્થીઓ અને વાલીઓ સાથે નોંધવામાં અને શેર કરવામાં મદદ કરે છે.'),
  _Item(_T.h, '1. તમારા ડેટા માટે કોણ જવાબદાર છે'),
  _Item(_T.p, 'જે શાળા અથવા સંસ્થા એપમાં તમારી નોંધણી કરે છે ("સંસ્થા / ઓર્ગેનાઇઝેશન") તે નક્કી કરે છે કે વિદ્યાર્થીનો કયો ડેટા દાખલ કરવો અને શા માટે. અમે એપ પ્રદાન કરીએ છીએ અને સંસ્થા વતી તે ડેટા પર પ્રક્રિયા કરીએ છીએ. અમે જે ડેટા સીધો એકત્રિત કરીએ છીએ (જેમ કે એપ ડાયગ્નોસ્ટિક્સ), તેના માટે અમે પોતે જવાબદાર છીએ. વિદ્યાર્થીના રેકોર્ડ વિશેના પ્રશ્નો માટે કૃપા કરીને સંસ્થાનો પણ સંપર્ક કરો.'),
  _Item(_T.h, '2. અમે કઈ માહિતી એકત્રિત કરીએ છીએ'),
  _Item(_T.kv, 'નામ, વર્ગ/ધોરણ, વિભાગ, રોલ નંબર, જન્મ તારીખ, પ્રોફાઇલ ફોટો, હાજરીના રેકોર્ડ, કસોટી અને પરીક્ષાના પરિણામો, ગૃહકાર્ય સોંપણીઓ અને સબમિશન, રજાની વિનંતીઓ', 'વિદ્યાર્થીઓ'),
  _Item(_T.kv, 'નામ, વિદ્યાર્થી સાથેનો સંબંધ, મોબાઇલ નંબર, ઇમેઇલ સરનામું, વિદ્યાર્થી વતી સબમિટ કરેલી રજાની વિનંતીઓ', 'માતા-પિતા / વાલીઓ'),
  _Item(_T.kv, 'નામ, મોબાઇલ નંબર અથવા ઇમેઇલ, ભૂમિકા, સંભાળેલા વર્ગો, નોંધેલી હાજરી, દાખલ કરેલા ગુણ, અપલોડ કરેલ અભ્યાસ સાહિત્ય અને ગૃહકાર્ય', 'શિક્ષકો / સ્ટાફ'),
  _Item(_T.kv, 'ઉપકરણ મોડેલ, ઓપરેટિંગ સિસ્ટમ, એપ વર્ઝન, IP સરનામું, ક્રેશ લૉગ્સ અને મૂળભૂત વપરાશ ડેટા, જે એપને કાર્યરત અને સુરક્ષિત રાખવા માટે વપરાય છે', 'બધા વપરાશકર્તાઓ (ટેકનિકલ)'),
  _Item(_T.p, 'અમે તમારું ચોક્કસ સ્થાન, સંપર્કો, માઇક્રોફોન રેકોર્ડિંગ્સ અથવા SMS સંદેશાઓ એકત્રિત કરતા નથી. જ્યારે તમે ફાઇલ અપલોડ કરવાનું પસંદ કરો ત્યારે જ એપ કેમેરા/ફાઇલની પરવાનગી માંગે છે.'),
  _Item(_T.h, '3. અમે માહિતીનો ઉપયોગ કેવી રીતે કરીએ છીએ'),
  _Item(_T.bullet, 'ખાતા બનાવવા અને સંચાલિત કરવા તથા દરેક વપરાશકર્તાને તેમની ભૂમિકા મુજબની જ માહિતી બતાવવા માટે'),
  _Item(_T.bullet, 'હાજરી, પરિણામો, ગૃહકાર્ય, અભ્યાસ સાહિત્ય અને રજાની વિનંતીઓ નોંધવા અને પ્રદર્શિત કરવા માટે'),
  _Item(_T.bullet, 'ગેરહાજરીની ચેતવણી, નવું ગૃહકાર્ય અને પરિણામની જાહેરાત જેવી સૂચનાઓ મોકલવા માટે'),
  _Item(_T.bullet, 'સહાય પૂરી પાડવા, ભૂલો સુધારવા અને એપને સુરક્ષિત રાખવા માટે'),
  _Item(_T.bullet, 'કાનૂની જવાબદારીઓનું પાલન કરવા માટે'),
  _Item(_T.p, 'અમે જાહેરાત, પ્રોફાઇલિંગ અથવા વર્તણૂકીય ટ્રેકિંગ માટે વિદ્યાર્થીઓના ડેટાનો ઉપયોગ કરતા નથી, અને અમે વ્યક્તિગત ડેટા વેચતા નથી.'),
  _Item(_T.h, '4. ડેટા કોણ જોઈ શકે છે'),
  _Item(_T.bullet, 'વિદ્યાર્થીઓ પોતાના રેકોર્ડ જોઈ શકે છે.'),
  _Item(_T.bullet, 'માતા-પિતા માત્ર પોતાના બાળકના રેકોર્ડ જોઈ શકે છે.'),
  _Item(_T.bullet, 'શિક્ષકો માત્ર તેમને સોંપેલા વર્ગો અને વિદ્યાર્થીઓને જોઈ શકે છે.'),
  _Item(_T.bullet, 'સંસ્થાના એડમિનિસ્ટ્રેટર્સ પોતાની સંસ્થાના રેકોર્ડ જોઈ શકે છે.'),
  _Item(_T.bullet, 'એક સંસ્થાનો ડેટા બીજી સંસ્થાને દેખાતો નથી.'),
  _Item(_T.h, '5. બાળકોની ગોપનીયતા'),
  _Item(_T.p, 'એપના ઘણા વપરાશકર્તાઓ 18 વર્ષથી નીચેના છે. બાળકનો ડેટા એપમાં દાખલ કરતા પહેલા માતા-પિતા અથવા વાલીની ચકાસાયેલ સંમતિ મેળવવાની જવાબદારી સંસ્થાની છે. અમે બાળકોને જાહેરાતો બતાવતા નથી, વ્યાપારી હેતુઓ માટે બાળકોના વર્તનને ટ્રેક કે મોનિટર કરતા નથી, અને લક્ષિત માર્કેટિંગ માટે બાળકોના ડેટાનો ઉપયોગ કરવા દેતા નથી. માતા-પિતા અથવા વાલી પોતાના બાળકના ડેટાની સમીક્ષા કરવા, સુધારવા અથવા કાઢી નાખવા માટે કોઈપણ સમયે અમારો અથવા સંસ્થાનો સંપર્ક કરી શકે છે.'),
  _Item(_T.h, '6. માહિતીની વહેંચણી'),
  _Item(_T.p, 'અમે ડેટા ફક્ત નીચેના સાથે જ શેર કરીએ છીએ:'),
  _Item(_T.bullet, 'વિદ્યાર્થીની પોતાની સંસ્થા અને તેના અધિકૃત વપરાશકર્તાઓ;'),
  _Item(_T.bullet, 'અમને એપ ચલાવવામાં મદદ કરતા સેવા પ્રદાતાઓ, જેમ કે Firebase / Google Cloud (હોસ્ટિંગ, પ્રમાણીકરણ, પુશ સૂચનાઓ, ક્રેશ રિપોર્ટિંગ). તેઓ ફક્ત અમારી સૂચનાઓ પર અને તેમની પોતાની ગોપનીયતા શરતો હેઠળ ડેટા પર પ્રક્રિયા કરે છે: https://firebase.google.com/support/privacy;'),
  _Item(_T.bullet, 'સત્તાવાળાઓ, જ્યાં કાયદા દ્વારા અથવા માન્ય કાનૂની આદેશ દ્વારા જરૂરી હોય.'),
  _Item(_T.p, 'એપમાં કોઈ તૃતીય-પક્ષ જાહેરાતો નથી.'),
  _Item(_T.h, '7. ડેટા સંગ્રહ અને સુરક્ષા'),
  _Item(_T.p, 'ડેટા એનક્રિપ્ટેડ (HTTPS/TLS) જોડાણો દ્વારા પ્રસારિત થાય છે અને ભારત/એશિયામાં સ્થિત સુરક્ષિત સર્વરો પર સંગ્રહિત થાય છે. લૉગિન અને ભૂમિકા-આધારિત પરવાનગીઓ દ્વારા ઍક્સેસ સુરક્ષિત છે. કોઈપણ સિસ્ટમ સંપૂર્ણપણે સુરક્ષિત નથી, પરંતુ અમે તમારી માહિતીને સુરક્ષિત રાખવા માટે યોગ્ય પગલાં લઈએ છીએ અને કાયદા મુજબ જરૂરી હોય ત્યાં અસરગ્રસ્ત વપરાશકર્તાઓ અને સત્તાવાળાઓને જાણ કરીશું.'),
  _Item(_T.h, '8. ડેટા જાળવણી'),
  _Item(_T.p, 'જ્યાં સુધી સંસ્થાનું ખાતું સક્રિય હોય ત્યાં સુધી અમે ડેટા રાખીએ છીએ. જ્યારે વિદ્યાર્થી સંસ્થા છોડે અથવા સંસ્થા તેનું ખાતું બંધ કરે, ત્યારે કાયદા મુજબ વધુ સમય રાખવાની જરૂર ન હોય તો 90 દિવસની અંદર ડેટા કાઢી નાખવામાં આવે છે અથવા અનામી બનાવવામાં આવે છે. તે પછી 30 દિવસમાં બેકઅપ્સ દૂર કરવામાં આવે છે.'),
  _Item(_T.h, '9. તમારા અધિકારો અને ખાતું કાઢી નાખવું'),
  _Item(_T.p, 'ડિજિટલ પર્સનલ ડેટા પ્રોટેક્શન એક્ટ, 2023 અને અન્ય લાગુ કાયદાઓ હેઠળ મંજૂર મુજબ, તમે તમારા વ્યક્તિગત ડેટાને ઍક્સેસ કરવા, સુધારવા, અપડેટ કરવા અથવા કાઢી નાખવા, અથવા સંમતિ પાછી ખેંચવાની વિનંતી કરી શકો છો.'),
  _Item(_T.bullet, 'એપમાં: સેટિંગ્સ > ખાતું કાઢી નાખો'),
  _Item(_T.bullet, 'ઇમેઇલ દ્વારા: contact@avyamlabs.com પર "Delete my data" વિષય સાથે. વિનંતીની ચકાસણી કરી શકીએ તે માટે કૃપા કરીને વપરાશકર્તાનું નામ, સંસ્થા અને નોંધાયેલ મોબાઇલ નંબર અથવા ઇમેઇલ જણાવો.'),
  _Item(_T.p, 'અમે 30 દિવસમાં જવાબ આપીએ છીએ. કાયદા દ્વારા અથવા સંસ્થાની કાનૂની જવાબદારીઓ માટે જરૂરી હોય તો કેટલાક રેકોર્ડ રાખવાની જરૂર પડી શકે છે.'),
  _Item(_T.h, '10. ફરિયાદ નિવારણ અધિકારી'),
  _Item(_T.p, 'નામ: કલ્પ પંચાલ\nઇમેઇલ: panchal_kalp@avyamlabs.com\nસરનામું: ગુજરાત, ભારત\nઅમે 72 કલાકમાં ફરિયાદો સ્વીકારવાનો અને 30 દિવસમાં તેનું નિરાકરણ લાવવાનો પ્રયાસ કરીએ છીએ.'),
  _Item(_T.h, '11. આ નીતિમાં ફેરફારો'),
  _Item(_T.p, 'અમે સમય સમય પર આ નીતિ અપડેટ કરી શકીએ છીએ. નવીનતમ સંસ્કરણ હંમેશા નવી "છેલ્લું અપડેટ" તારીખ સાથે આ પૃષ્ઠ પર રહેશે. મહત્વપૂર્ણ ફેરફારો માટે અમે એપમાં વપરાશકર્તાઓને જાણ કરીશું.'),
  _Item(_T.h, '12. અમારો સંપર્ક કરો'),
  _Item(_T.p, 'અવ્યમ લેબ્સ\nઇમેઇલ: contact@avyamlabs.com\nસરનામું: ગુજરાત, ભારત'),
];

Future<void> showPrivacyPolicyDialog(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  final isGu = Localizations.localeOf(context).languageCode == 'gu';
  final policyItems = isGu ? _policyGu : _policy;
  final policyUpdated = isGu ? _policyUpdatedGu : _policyUpdatedEn;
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
                        Text(policyUpdated, style: body(10.5, w: FontWeight.w600, color: AppConstants.outline)),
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
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: policyItems.map(item).toList()),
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
