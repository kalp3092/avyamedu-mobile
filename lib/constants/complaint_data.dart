class ComplaintItem {
  final String id;
  final String textEn;
  final String textGu;
  final String phoneticGu;

  const ComplaintItem({
    required this.id,
    required this.textEn,
    required this.textGu,
    required this.phoneticGu,
  });

  String formatted([String? langCode]) {
    if (langCode == 'gu') {
      return textGu;
    }
    return textEn;
  }

  String get fullLabel => '$textEn ($textGu)';
}

class ComplaintCategory {
  final String id;
  final String titleEn;
  final String titleGu;
  final String phoneticGu;
  final List<ComplaintItem> items;

  const ComplaintCategory({
    required this.id,
    required this.titleEn,
    required this.titleGu,
    required this.phoneticGu,
    required this.items,
  });

  String formatted([String? langCode]) {
    if (langCode == 'gu') {
      return titleGu;
    }
    return titleEn;
  }

  String get fullTitle => '$titleEn ($titleGu)';
}

class ComplaintData {
  static const List<ComplaintCategory> categories = [
    ComplaintCategory(
      id: 'behaviour',
      titleEn: '1. Behaviour and classroom conduct',
      titleGu: 'વર્તન અને વર્ગખંડની શિસ્ત',
      phoneticGu: 'VARTAN ANE VARGKHANDNI SHIST',
      items: [
        ComplaintItem(
          id: 'disrupting',
          textEn: 'Disrupting classroom activities',
          textGu: 'વર્ગના કાર્યમાં વિક્ષેપ કરે છે',
          phoneticGu: 'VARG NAA KARYA MAA VIKSHEP KARE CHE',
        ),
        ComplaintItem(
          id: 'talking',
          textEn: 'Talking during class',
          textGu: 'ચાલુ ક્લાસમાં વાતો કરે છે',
          phoneticGu: 'CHAALU CLASS MAA VAATO KARE CHE',
        ),
        ComplaintItem(
          id: 'discipline_reminder',
          textEn: 'Needs reminder to maintain classroom discipline',
          textGu: 'વર્ગખંડમાં શિસ્ત જાળવવા માટે યાદ કરાવવું પડે છે',
          phoneticGu: 'VARGKHANDMAA SHIST JAADAVVA MAATE YAAD KARAVVU PADE CHE',
        ),
        ComplaintItem(
          id: 'focus_support',
          textEn: 'Needs support in staying focused during lessons',
          textGu: 'એકાગ્રતા વધે તેવા પ્રયત્ન કરશો',
          phoneticGu: 'EKAGRATA VADHE TEVA PRAYATNA KARSHO',
        ),
        ComplaintItem(
          id: 'accountability',
          textEn: 'Accountability is expected',
          textGu: 'જવાબદાર બને તે અત્યંત જરૂરી',
          phoneticGu: 'JAVABDAAR BANE TE ATYANT JARURI',
        ),
      ],
    ),
    ComplaintCategory(
      id: 'uniform',
      titleEn: '2. Uniform and dress code',
      titleGu: 'ગણવેશ અને પોશાકના નિયમો',
      phoneticGu: 'GANVESH ANE POSHAAKNA NIYAMO',
      items: [
        ComplaintItem(
          id: 'proper_dress',
          textEn: 'Requesting a proper dress code',
          textGu: 'ક્લાસને અનુરૂપ ગણવેશ પહેરવા વિનંતી',
          phoneticGu: 'Class ne anurup ganvesh peherva vinanti',
        ),
        ComplaintItem(
          id: 'personal_neatness',
          textEn: 'Needs attention to personal neatness',
          textGu: 'વ્યક્તિગત સ્વચ્છતા જાળવવા વિનંતી',
          phoneticGu: 'vyaktigat sudhadta jaadavva vinanti',
        ),
      ],
    ),
    ComplaintCategory(
      id: 'homework',
      titleEn: '3. Homework',
      titleGu: 'ગૃહકાર્ય / હોમવર્ક',
      phoneticGu: 'GRUHKARYA / HOMEWORK',
      items: [
        ComplaintItem(
          id: 'hw_not_completed',
          textEn: 'Homework not completed',
          textGu: 'ગૃહકાર્ય પૂરું કર્યું નથી',
          phoneticGu: 'gruhkaarya puru karyu nathi',
        ),
        ComplaintItem(
          id: 'hw_not_submitted',
          textEn: 'Homework not submitted',
          textGu: 'ગૃહકાર્ય રજૂ કર્યું નથી',
          phoneticGu: 'gruhkaarya raju karyu nathi',
        ),
        ComplaintItem(
          id: 'hw_corrections',
          textEn: 'Homework corrections pending',
          textGu: 'ગૃહકાર્યમાં જરૂરી સુધારા કરાવવાના બાકી છે',
          phoneticGu: 'gruhkaaryamaa jaruri sudhaara karaavvaana baaki che',
        ),
      ],
    ),
    ComplaintCategory(
      id: 'classwork',
      titleEn: '4. Classwork',
      titleGu: 'વર્ગકાર્ય',
      phoneticGu: 'VARGKARYA',
      items: [
        ComplaintItem(
          id: 'cw_incomplete',
          textEn: 'Classwork incomplete',
          textGu: 'વર્ગકાર્ય અધૂરું છે',
          phoneticGu: 'vargkaarya adhuru che',
        ),
        ComplaintItem(
          id: 'cw_handwriting',
          textEn: 'Needs improvement in handwriting',
          textGu: 'અક્ષરમાં સુધારાની જરૂર છે',
          phoneticGu: 'akshar maa sudhaara ni jarur che',
        ),
        ComplaintItem(
          id: 'cw_no_notebook',
          textEn: 'Not carrying classwork notebook',
          textGu: 'વર્ગકાર્યની ચોપડી લાવતા નથી',
          phoneticGu: 'vargkaarya ni chopdi laavta nathi',
        ),
      ],
    ),
    ComplaintCategory(
      id: 'academic',
      titleEn: '5. Academic progress',
      titleGu: 'શૈક્ષણિક પ્રગતિ',
      phoneticGu: 'SAIKSHANIK PRAGATI',
      items: [
        ComplaintItem(
          id: 'acad_practice',
          textEn: 'Needs additional practice',
          textGu: 'વધુ પ્રેક્ટિસની જરૂર છે',
          phoneticGu: 'vadhu practiceni jarur che',
        ),
        ComplaintItem(
          id: 'acad_revision',
          textEn: 'Needs thorough revision of previous topics/classes',
          textGu: 'અગાઉ ભણાવેલા મુદ્દાનું પુનરાવર્તનની જરૂર છે',
          phoneticGu: 'agaavu bhanaavela mudaanu punaraavartan ni jarur che',
        ),
        ComplaintItem(
          id: 'acad_tests',
          textEn: 'Needs attention on tests and results',
          textGu: 'ટેસ્ટના પરિણામ પર ધ્યાન આપવાની જરૂર',
          phoneticGu: 'testna parinaam par dhyaan aapvaani jarur',
        ),
      ],
    ),
    ComplaintCategory(
      id: 'attendance',
      titleEn: '6. Attendance',
      titleGu: 'હાજરી',
      phoneticGu: 'HAAJRI',
      items: [
        ComplaintItem(
          id: 'att_late',
          textEn: 'Late arrival',
          textGu: 'મોડા આવે છે',
          phoneticGu: 'modaa aave che',
        ),
        ComplaintItem(
          id: 'att_absent',
          textEn: 'Frequent absence',
          textGu: 'વારંવાર ગેરહાજર રહેવું',
          phoneticGu: 'vaaramvaar ger haajar rehvu',
        ),
        ComplaintItem(
          id: 'att_irregular',
          textEn: 'Irregular',
          textGu: 'અનિયમિત',
          phoneticGu: 'aniyamit',
        ),
      ],
    ),
  ];

  static const String customTitleEn = '7. Custom';
  static const String customTitleGu = '૭. અન્ય નોંધ / ફરિયાદ';

  static String formatForDisplay(String rawLine, [String? langCode]) {
    final isGu = langCode == 'gu';
    for (final cat in categories) {
      for (final it in cat.items) {
        final fullKey = '${it.textEn} (${it.textGu})';
        if (rawLine == fullKey || rawLine == it.textEn || rawLine == it.textGu) {
          return isGu ? it.textGu : it.textEn;
        }
      }
    }
    return rawLine;
  }
}
