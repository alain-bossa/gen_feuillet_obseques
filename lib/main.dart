import 'dart:convert';
import 'dart:typed_data';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

void main() {
  runApp(const FeuilletObsequesApp());
}

class FeuilletObsequesApp extends StatelessWidget {
  const FeuilletObsequesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Feuillet Obsèques - Paroisse St Joseph des Jalles',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const FeuilletFormPage(),
    );
  }
}

class FeuilletFormPage extends StatefulWidget {
  const FeuilletFormPage({super.key});

  @override
  State<FeuilletFormPage> createState() => _FeuilletFormPageState();
}

class _FeuilletFormPageState extends State<FeuilletFormPage> {
  // Listes identiques au script Python
  final List<String> titres = ['Mr', 'Mme'];
  final List<String> lectures = List.generate(17, (i) => 'L${i + 1}');
  final List<String> psaumes = [
    'Ps4',
    'Ps8',
    'Ps22',
    'Ps26',
    'Ps33',
    'Ps85',
    'Ps102',
    'Ps129',
  ];
  final List<String> evangiles = List.generate(16, (i) => 'E${i + 1}');
  final List<String> pus = ['PU1', 'PU2'];
  final List<String> refrains = ['R1', 'R2', 'R3', 'R4'];
  final List<String> eglises = [
    'Saint Médard en Jalles',
    'Saint Aubin de Médoc',
    'Notre dame de la Merci - Le Haillan',
    'Saint Hilaire - Le Taillan Médoc',
  ];
  final List<String> celebrants = ['Pretre', 'Officiant'];
  final List<String> typesCelebration = ['messe', 'celebration'];
  final List<String> chantsCommunion = [
    '_Venez approchons nous',
    '_Allez à Jésus',
    '_Qui mange ma chair',
    '_Le seigneur est ma lumière',
  ];

  static const String notrePereTxt = '''
Notre Père qui es aux cieux
Que ton nom soit sanctifié,
Que ton règne vienne
Que ta volonté soit faite
sur la terre comme au ciel.
Donne-nous aujourd’hui
Notre pain de ce jour.
Pardonne-nous nos offenses
Comme nous pardonnons aussi
À ceux qui nous ont offensés.
Et ne nous laisse pas entrer en tentation,
Mais délivre-nous du mal.
Amen''';

  static const String jeVousSalueMarieTxt = '''
Je vous salue,
Marie pleine de grâce ;
Le Seigneur est avec vous.
Vous êtes bénie entre
toutes les femmes
Et Jésus, le fruit de vos
entrailles, est béni.
Sainte Marie, Mère de Dieu,
Priez pour nous pauvres pécheurs,
Maintenant et à l’heure de notre mort.
Amen''';

  static const String Sanctus = '''
Sanctus :
Saint, saint, saint, le Seigneur, Dieu de l'univers !  Le ciel et la terre sont remplis de sa gloire. 
Hosanna au plus haut des cieux. 
Béni soit Celui qui est venu et qui viendra au nom du Seigneur.
Hosanna au plus haut des cieux.''';

  static const String AgnusDei = '''
Agnus Dei :
Agneau de Dieu, qui enlèves les péchés du monde, prends pitié de nous. 
Agneau de Dieu, qui enlèves les péchés du monde, prends pitié de nous. 
Agneau de Dieu, qui enlèves les péchés du monde, donne-nous la paix. ''';

  static const String oraisonEtEnvoi = '''
Oraison et Envoi : 
  Des corbeilles seront présentes à la sortie. Si vous le souhaitez, vous pouvez manifester, par un don, votre participation à la vie matérielle de notre paroisse. L’Église en France n’a pas d’autres ressources financières que les dons des fidèles. Faire un don, c’est donner un peu de soi pour soutenir la mission de notre paroisse.''';

  static const String acclamationEvangile = '''
Acclamation de l’Évangile:
  Alléluia''';

  static const String tempsDePrierePerso = '''
Temps de prière personnelle : 
  La musique peut nous aider à laisser résonner les paroles entendues, à nous recueillir, à prier.''';

  // Valeurs sélectionnées
  String selectedTitre = 'Mr';
  final TextEditingController prenomCtrl = TextEditingController();
  final TextEditingController nomCtrl = TextEditingController();
  final TextEditingController dateCtrl = TextEditingController();

  String selectedLecture = 'L1';
  String selectedPsaume = 'Ps4';
  String selectedEvangile = 'E1';
  String selectedPU = 'PU1';
  String selectedRefrain = 'R1';
  String selectedEglise = 'Saint Médard en Jalles';
  String selectedCelebrant = 'Officiant';
  String selectedMesse = 'celebration';
  String selectedChantComm = '_Venez approchons nous';

  Uint8List? customImageBytes;
  String? customImageName;
  bool isGenerating = false;
  String? customChantCommText;
  String? customChantCommName;

  void _onMesseChanged(String? val) {
    if (val == null) return;
    setState(() {
      selectedMesse = val;
      if (selectedMesse == 'messe') {
        selectedCelebrant = 'Pretre';
      }
    });
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final XFile? file = await picker.pickImage(source: ImageSource.gallery);
    if (file != null) {
      final bytes = await file.readAsBytes();
      setState(() {
        customImageBytes = bytes;
        customImageName = file.name;
      });
    }
  }

  Future<void> _pickChantCommFile() async {
    const typeGroup = XTypeGroup(
      label: 'Texte',
      extensions: ['txt'],
      mimeTypes: ['text/plain'],
    );

    final XFile? file = await openFile(acceptedTypeGroups: [typeGroup]);
    if (file == null) return;

    if (!file.name.toLowerCase().endsWith('.txt')) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner un fichier texte (.txt).'),
        ),
      );
      return;
    }

    final bytes = await file.readAsBytes();
    final cleaned = utf8
        .decode(bytes, allowMalformed: true)
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .trim();

    if (cleaned.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le fichier texte sélectionné est vide.')),
      );
      return;
    }

    if (!mounted) return;
    setState(() {
      customChantCommText = cleaned;
      customChantCommName = file.name;
    });
  }

  Future<String> _loadAssetText(String fileName) async {
    try {
      final raw = await rootBundle.loadString('assets/donnees/$fileName');
      return raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();
    } catch (_) {
      return '';
    }
  }

  Future<pw.MemoryImage?> _loadAssetImage(String fileName) async {
    try {
      final data = await rootBundle.load('assets/donnees/$fileName');
      return pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  /// Prépare le texte de la PU avec remplacement de _iel_, _Refrain et _Prenom_
  Future<String> _buildPreparedPuText() async {
    final rawPU = await _loadAssetText('$selectedPU.txt');
    final refrainContent = await _loadAssetText('$selectedRefrain.txt');
    final pronom = selectedTitre == 'Mr' ? 'il' : 'elle';

    return rawPU
        .replaceAll('_iel_', pronom)
        .replaceAll('_Refrain_', refrainContent)
        .replaceAll('_Prenom_', prenomCtrl.text.trim());
  }

  /// Exporte textePU dans un fichier PU.txt (téléchargement navigateur sur Web / partage sur mobile & desktop)
  Future<void> _exportPuTxt() async {
    final textePU = await _buildPreparedPuText();
    final bytes = Uint8List.fromList(utf8.encode(textePU));
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'PU.txt',
    );
  }

  // cette fonction sert à normaliser les apostrophes - c'est pour les apk android sinon on a un caractere bizarre
  String _normalizePdfApostrophes(String input) {
    return input
        .replaceAll('\u2019', "'") // ’ (apostrophe courbe droite)
        .replaceAll('\u2018', "'") // ‘ (guillemet/apostrophe courbe gauche)
        .replaceAll('\u02BC', "'") // ʼ (lettre modificative apostrophe)
        .replaceAll('´', "'")       // accent aigu utilisé comme apostrophe
        .replaceAll('`', "'");      // accent grave
  }

  /// Découpe evangileTxt en (partieGauche, partieDroite) selon la proportion
  /// de lignes à placer en bas du volet gauche sur la page 2.
  (String, String) _splitEvangileLines(
      String text, {
        double leftRatio = 0.45,
      }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return ('', '');

    final lines = trimmed.split('\n');
    if (lines.length <= 2) return (trimmed, '');

    final int splitIndex = (lines.length * leftRatio).round().clamp(1, lines.length - 1);
    final leftPart = lines.take(splitIndex).join('\n');
    final rightPart = lines.skip(splitIndex).join('\n');
    return (leftPart, rightPart);
  }

  /// Affiche le texte en 1 colonne si court, ou en 2 sous-colonnes si long
  /// afin d'éviter une police trop petite à l'impression.
  pw.Widget _buildAdaptiveTwoColumnText({
    required String rawText,
    required double totalWidth,
    required double maxHeight,
    double singleColFontSize = 10.5,
    double twoColFontSize = 9.0,
    double minFontSize = 7.0,
    int twoColThresholdChars = 30500,
    int boldLinesCount = 1,
    String texteAssemblee = '',
  }) {
    if (rawText.trim().isEmpty) return pw.SizedBox();

    final isLong =
        (rawText.length + texteAssemblee.length) >= twoColThresholdChars;

    if (!isLong) {
      return pw.SizedBox(
        width: totalWidth,
        height: maxHeight,
        child: pw.FittedBox(
          fit: pw.BoxFit.scaleDown,
          alignment: pw.Alignment.topLeft,
          child: pw.SizedBox(
            width: totalWidth,
            child: _buildFlowZone(
              rawText: rawText,
              maxWidth: totalWidth,
              maxHeight: maxHeight,
              initialFontSize: singleColFontSize,
              minFontSize: minFontSize,
              boldLinesCount: boldLinesCount,
              texteAssemblee: texteAssemblee,
            ),
          ),
        ),
      );
    }

    const double colGap = 10;
    final double subColWidth = (totalWidth - colGap) / 2;
    final lines = rawText.split('\n');
    final int mid = (lines.length / 2).ceil();

    final leftText = lines.take(mid).join('\n');
    final rightText = lines.skip(mid).join('\n');

    return pw.SizedBox(
      width: totalWidth,
      height: maxHeight,
      child: pw.FittedBox(
        fit: pw.BoxFit.scaleDown,
        alignment: pw.Alignment.topLeft,
        child: pw.SizedBox(
          width: totalWidth,
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(
                width: subColWidth,
                child: _buildFlowZone(
                  rawText: leftText,
                  maxWidth: subColWidth,
                  maxHeight: maxHeight,
                  initialFontSize: twoColFontSize,
                  minFontSize: minFontSize,
                  boldLinesCount: boldLinesCount,
                  texteAssemblee: texteAssemblee,
                ),
              ),
              pw.SizedBox(width: colGap),
              pw.SizedBox(
                width: subColWidth,
                child: _buildFlowZone(
                  rawText: rightText,
                  maxWidth: subColWidth,
                  maxHeight: maxHeight,
                  initialFontSize: twoColFontSize,
                  minFontSize: minFontSize,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Reproduit la boucle de réduction automatique de police
  /// pour éviter tout débordement dans une zone de largeur/hauteur donnée.
  double _computeAdaptiveFontSize({
    required String text,
    required double maxWidth,
    required double maxHeight,
    required double initialFontSize,
    double minFontSize = 5.0,
    double step = 0.25,
  }) {
    if (text.trim().isEmpty) return initialFontSize;
    double size = initialFontSize;
    final lines = text.split('\n');

    while (size > minFontSize) {
      final charsPerLine = (maxWidth / (size * 0.62)).floor().clamp(1, 1000);
      int totalVisualLines = 0;
      for (final line in lines) {
        if (line.isEmpty) {
          totalVisualLines += 1;
        } else {
          totalVisualLines += (line.length / charsPerLine).ceil();
        }
      }
      final estimatedHeight = totalVisualLines * (size * 1.40);
      if (estimatedHeight <= maxHeight) {
        break;
      }
      size -= step;
    }
    return size < minFontSize ? minFontSize : size;
  }

  /// Construit un bloc de texte stylé avec adaptation dynamique de la police
  pw.Widget _buildFlowZone({
    required String rawText,
    double maxWidth = 360,
    double maxHeight = 250,
    double initialFontSize = 10.5,
    double minFontSize = 5.5,
    int boldLinesCount = 0,
    String texteAssemblee = '',
    pw.TextAlign align = pw.TextAlign.left,
  }) {
    if (rawText.trim().isEmpty) return pw.SizedBox();

    final fullText =
    texteAssemblee.isNotEmpty ? '$rawText\n$texteAssemblee' : rawText;

    final double fontSize = _computeAdaptiveFontSize(
      text: fullText,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      initialFontSize: initialFontSize,
      minFontSize: minFontSize,
      step: 0.5,
    );

    final lines = rawText.split('\n');
    final spans = <pw.TextSpan>[];
    for (int i = 0; i < lines.length; i++) {
      final isBold =
          i < boldLinesCount || (i == 0 && texteAssemblee.isNotEmpty);
      final suffix = (i < lines.length - 1) ? '\n' : '';
      spans.add(
        pw.TextSpan(
          text: '${lines[i]}$suffix',
          style: pw.TextStyle(
            fontSize: fontSize,
            lineSpacing: 1.5,
            fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
      );
      if (i == 0 && texteAssemblee.isNotEmpty) {
        spans.add(
          pw.TextSpan(
            text: '$texteAssemblee\n',
            style: pw.TextStyle(
              fontSize: (fontSize - 1.2).clamp(minFontSize, initialFontSize),
              lineSpacing: 1.5,
              fontStyle: pw.FontStyle.italic,
            ),
          ),
        );
      }
    }

    return pw.RichText(
      textAlign: align,
      text: pw.TextSpan(children: spans),
    );
  }

  /// Place un texte à gauche et une illustration à droite sur la même ligne
  pw.Widget _buildTextWithSideImage({
    required String rawText,
    required pw.MemoryImage? sideImage,
    required double totalWidth,
    required double maxHeight,
    double imageWidth = 65,
    double imageHeight = 78,
    double gap = 8,
    double initialFontSize = 10.0,
    int boldLinesCount = 1,
  }) {
    if (rawText.trim().isEmpty) return pw.SizedBox();

    final hasImage = sideImage != null;
    final textWidth = hasImage ? (totalWidth - imageWidth - gap) : totalWidth;

    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.SizedBox(
          width: textWidth,
          child: _buildFlowZone(
            rawText: rawText,
            maxWidth: textWidth,
            maxHeight: maxHeight,
            initialFontSize: initialFontSize,
            boldLinesCount: boldLinesCount,
          ),
        ),
        if (hasImage) ...[
          pw.SizedBox(width: gap),
          pw.SizedBox(
            width: imageWidth,
            height: imageHeight,
            child: pw.Image(sideImage, fit: pw.BoxFit.contain),
          ),
        ],
      ],
    );
  }

  Future<Uint8List> _buildPdfBytes() async {
    final pdf = pw.Document();

    final fontRegular = await PdfGoogleFonts.notoSansRegular();
    final fontBold = await PdfGoogleFonts.notoSansBold();
    final fontItalic = await PdfGoogleFonts.notoSansItalic();

    final intentionTxt = await _loadAssetText('$selectedEglise.txt');
    final cel1 = await _loadAssetText('${selectedCelebrant}1.txt');
    final cel2 = await _loadAssetText('${selectedCelebrant}2.txt');
    final cel3 = await _loadAssetText('${selectedCelebrant}3.txt');
    final cel4 = await _loadAssetText('${selectedCelebrant}4.txt');
    final cel5 = await _loadAssetText('${selectedCelebrant}5.txt');
    final lectureTxt = await _loadAssetText('$selectedLecture.txt');
    final psaumeTxt = await _loadAssetText('$selectedPsaume.txt');
    final evangileTxt = await _loadAssetText('$selectedEvangile.txt');
    final refrainTxt = await _loadAssetText('$selectedRefrain.txt');
    final chantCommTxt = selectedMesse == 'messe'
        ? (customChantCommText ?? await _loadAssetText('$selectedChantComm.txt'))
        : '';

    final notrePereImage = await _loadAssetImage('notre_pere.jpg');
    final jeVousSalueImage = await _loadAssetImage('je_vous_salue_marie.jpg');
    final acclamationImage =
    await _loadAssetImage('acclamation_evangile.jpg');

    Uint8List imageBytes;
    if (customImageBytes != null) {
      imageBytes = customImageBytes!;
    } else {
      final imgData =
      await rootBundle.load('assets/donnees/$selectedEglise.jpg');
      imageBytes = imgData.buffer.asUint8List();
    }
    final egliseImage = pw.MemoryImage(imageBytes);

    final celleOuCelui = selectedTitre == 'Mme' ? 'celle' : 'celui';
    final priereLitanique = '''
Prière litanique
  Prends avec toi Seigneur $celleOuCelui que nous aimons.''';

    const pageFormat = PdfPageFormat(841.89, 600, marginAll: 24);
    const double colWidth = (841.89 - 48 - 24) / 2;
    const double zoneWidth = colWidth - 20;
    const double contentWidth = colWidth - 10;
    const double gap = 8;
    final double headerTextWidth = (contentWidth - gap) * (2 / 3);
    final double headerImageWidth = contentWidth - headerTextWidth - gap;

    final (evangileLeftTxt, evangileRightTxt) = selectedMesse == 'messe'
        ? _splitEvangileLines(evangileTxt, leftRatio: 0.55)
        : ('', '');

    final baseTheme = pw.ThemeData.withFont(
      base: fontRegular,
      bold: fontBold,
      italic: fontItalic,
    );

    // PAGE 1 : Volet gauche (fin / prières / intention) + Volet droit (en-tête + image + cel1 + lecture + cel5)
    pdf.addPage(
      pw.Page(
        pageFormat: pageFormat,
        theme: baseTheme,
        build: (context) {
          return pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(
                width: colWidth,
                padding: const pw.EdgeInsets.only(right: 10),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.SizedBox(height: 5),
                    _buildTextWithSideImage(
                      rawText: _normalizePdfApostrophes(notrePereTxt),
                      sideImage: notrePereImage,
                      totalWidth: zoneWidth,
                      maxHeight: 155,
                      imageWidth: 62,
                      imageHeight: 76,
                      initialFontSize: 10.0,
                      boldLinesCount: 1,
                    ),
                    pw.SizedBox(height: 10),
                    _buildFlowZone(
                      rawText: tempsDePrierePerso,
                      maxWidth: zoneWidth,
                      maxHeight: 55,
                      initialFontSize: 8,
                      boldLinesCount: 1,
                    ),
                    pw.SizedBox(height: 10),
                    _buildFlowZone(
                      rawText: priereLitanique,
                      maxWidth: zoneWidth,
                      maxHeight: 50,
                      initialFontSize: 9.5,
                      boldLinesCount: 1,
                    ),
                    pw.SizedBox(height: 10),
                    _buildTextWithSideImage(
                      rawText: _normalizePdfApostrophes(jeVousSalueMarieTxt),
                      sideImage: jeVousSalueImage,
                      totalWidth: zoneWidth,
                      maxHeight: 130,
                      imageWidth: 62,
                      imageHeight: 78,
                      initialFontSize: 10.0,
                      boldLinesCount: 1,
                    ),
                    pw.SizedBox(height: 12),
                    _buildFlowZone(
                      rawText: _normalizePdfApostrophes(oraisonEtEnvoi),
                      maxWidth: zoneWidth,
                      maxHeight: 85,
                      initialFontSize: 8,
                      boldLinesCount: 1,
                    ),
                    pw.SizedBox(height: 12),
                    _buildFlowZone(
                      rawText: cel4,
                      maxWidth: zoneWidth,
                      maxHeight: 80,
                      initialFontSize: 9.5,
                    ),
                    pw.SizedBox(height: 20),
                    _buildFlowZone(
                      rawText: "      ",
                      maxWidth: zoneWidth,
                      maxHeight: 70,
                      initialFontSize: 8,
                    ),
                    pw.SizedBox(height: 5),
                    _buildFlowZone(
                      rawText: intentionTxt,
                      maxWidth: zoneWidth,
                      maxHeight: 70,
                      initialFontSize: 7,
                    ),
                  ],
                ),
              ),
              pw.VerticalDivider(
                  width: 24, thickness: 0.5, color: PdfColors.grey400),
              pw.Container(
                width: colWidth,
                padding: const pw.EdgeInsets.only(left: 10),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.SizedBox(
                          width: headerTextWidth,
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.center,
                            children: [
                              pw.Text(
                                'Eglise $selectedEglise',
                                textAlign: pw.TextAlign.center,
                                style: pw.TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                              pw.SizedBox(height: 4),
                              pw.Text(
                                '${prenomCtrl.text.trim()}  ${nomCtrl.text.trim().toUpperCase()}',
                                textAlign: pw.TextAlign.center,
                                style: pw.TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                              pw.SizedBox(height: 3),
                              pw.Text(
                                dateCtrl.text.trim(),
                                textAlign: pw.TextAlign.center,
                                style: const pw.TextStyle(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        pw.SizedBox(width: gap),
                        pw.SizedBox(
                          width: headerImageWidth,
                          height: 82,
                          child: pw.Image(egliseImage, fit: pw.BoxFit.contain),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 8),
                    _buildFlowZone(
                      rawText: _normalizePdfApostrophes(cel1),
                      maxWidth: zoneWidth,
                      maxHeight: 110,
                      initialFontSize: 8,
                    ),
                    pw.SizedBox(height: 5),
                    _buildFlowZone(
                      rawText: '''Rite pénitentiel:
Seigneur, prends pitié de nous
Ô Christ, prends pitié de nous
Seigneur, prends pitié de nous''',
                      maxWidth: zoneWidth,
                      maxHeight: 85,
                      initialFontSize: 9.5,
                      boldLinesCount: 1,
                    ),
                    pw.SizedBox(height: 8),
                    _buildAdaptiveTwoColumnText(
                      rawText: _normalizePdfApostrophes(lectureTxt),
                      totalWidth: zoneWidth,
                      maxHeight: 295,
                      singleColFontSize: 10.5,
                      twoColFontSize: 9.0,
                      minFontSize: 7.0,
                      twoColThresholdChars: 1200,
                      boldLinesCount: 1,
                      texteAssemblee: '',
                    ),
                    pw.SizedBox(height: 6),
                    _buildFlowZone(
                      rawText: cel5,
                      maxWidth: zoneWidth,
                      maxHeight: 80,
                      initialFontSize: 8,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

// PAGE 2 : Volet gauche (Psaume + Acclamation + cel2 [+ début Évangile si messe])
//          Volet droit (Évangile [+ suite Évangile si messe] + cel3 + Refrain [+ chantComm si messe])
    pdf.addPage(
      pw.Page(
        pageFormat: pageFormat,
        theme: baseTheme,
        build: (context) {
          return pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // --- VOLET GAUCHE ---
              pw.Expanded(
                child: pw.Padding(
                  padding: const pw.EdgeInsets.only(right: 10),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      if (selectedMesse == 'celebration') ...[
                        _buildAdaptiveTwoColumnText(
                          rawText: _normalizePdfApostrophes(psaumeTxt),
                          totalWidth: zoneWidth,
                          maxHeight: 405,
                          singleColFontSize: 10.5,
                          twoColFontSize: 9.0,
                          minFontSize: 7.0,
                          twoColThresholdChars: 1200,
                          boldLinesCount: 3,
                          texteAssemblee: '',
                        ),
                      ],
                      if (selectedMesse == 'messe') ...[
                        pw.SizedBox(height: 8),
                        _buildAdaptiveTwoColumnText(
                          rawText: _normalizePdfApostrophes(psaumeTxt),
                          totalWidth: zoneWidth,
                          maxHeight: 190,
                          singleColFontSize: 10.5,
                          twoColFontSize: 9.0,
                          minFontSize: 7.0,
                          twoColThresholdChars: 400,
                          boldLinesCount: 3,
                          texteAssemblee: '',
                        ),
                      ],
                      pw.SizedBox(height: 8),
                      _buildTextWithSideImage(
                        rawText: _normalizePdfApostrophes(acclamationEvangile),
                        sideImage: acclamationImage,
                        totalWidth: zoneWidth,
                        maxHeight: 75,
                        imageWidth: 62,
                        imageHeight: 62,
                        initialFontSize: 10.0,
                        boldLinesCount: 1,
                      ),
                      pw.SizedBox(height: 10),
                      _buildFlowZone(
                        rawText: cel2,
                        maxWidth: zoneWidth,
                        maxHeight: 75,
                        initialFontSize: 9.5,
                      ),
                      if (selectedMesse == 'messe') ...[
                        pw.SizedBox(height: 10),
                        _buildAdaptiveTwoColumnText(
                          rawText: _normalizePdfApostrophes(evangileLeftTxt),
                          totalWidth: zoneWidth,
                          maxHeight: 235,
                          singleColFontSize: 10.5,
                          twoColFontSize: 9.0,
                          minFontSize: 7.0,
                          twoColThresholdChars: 750,
                          boldLinesCount: 1,
                          texteAssemblee:
                          '    Assemblée : Gloire à Toi Seigneur',
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              pw.VerticalDivider(
                  width: 16, thickness: 0.5, color: PdfColors.grey400),

              // --- VOLET DROIT ---
              pw.Expanded(
                child: pw.Padding(
                  padding: const pw.EdgeInsets.only(left: 10),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      if (selectedMesse == 'celebration') ...[
                        _buildAdaptiveTwoColumnText(
                          rawText: _normalizePdfApostrophes(evangileTxt),
                          totalWidth: zoneWidth,
                          maxHeight: 405,
                          singleColFontSize: 10.5,
                          twoColFontSize: 9.0,
                          minFontSize: 7.0,
                          twoColThresholdChars: 1200,
                          boldLinesCount: 1,
                          texteAssemblee:
                          '    Assemblée : Gloire à Toi Seigneur',
                        ),
                      ],
                      if (selectedMesse == 'messe') ...[
                        _buildAdaptiveTwoColumnText(
                          rawText: _normalizePdfApostrophes(evangileRightTxt),
                          totalWidth: zoneWidth,
                          maxHeight: 180,
                          singleColFontSize: 10.5,
                          twoColFontSize: 9.0,
                          minFontSize: 7.0,
                          twoColThresholdChars: 600,
                          boldLinesCount: 0,
                          texteAssemblee: '',
                        ),
                      ],
                      pw.SizedBox(height: 8),
                      _buildFlowZone(
                        rawText: _normalizePdfApostrophes(cel3),
                        maxWidth: zoneWidth,
                        maxHeight: 40,
                        initialFontSize: 9.0,
                      ),
                      pw.SizedBox(height: 8),
                      _buildFlowZone(
                        rawText: refrainTxt,
                        maxWidth: zoneWidth,
                        maxHeight: 40,
                        initialFontSize: 9,
                        boldLinesCount: 1,
                      ),
                      if (selectedMesse == 'messe') ...[
                        pw.SizedBox(height: 8),
                        _buildFlowZone(
                          rawText: Sanctus,
                          maxWidth: zoneWidth,
                          maxHeight: 55,
                          initialFontSize: 7,
                          boldLinesCount: 1,
                        ),
                        pw.SizedBox(height: 8),
                        _buildFlowZone(
                          rawText: AgnusDei,
                          maxWidth: zoneWidth,
                          maxHeight: 45,
                          initialFontSize: 7,
                          boldLinesCount: 1,
                        ),
                        pw.SizedBox(height: 10),
                        _buildAdaptiveTwoColumnText(
                          rawText: _normalizePdfApostrophes(chantCommTxt),
                          totalWidth: zoneWidth,
                          maxHeight: 165,
                          singleColFontSize: 10.5,
                          twoColFontSize: 9.0,
                          minFontSize: 6.0,
                          twoColThresholdChars: 350,
                          boldLinesCount: 1,
                          texteAssemblee: '',
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  Future<void> _onGeneratePressed() async {
    setState(() => isGenerating = true);
    try {
      final pdfBytes = await _buildPdfBytes();
      if (!mounted) return;
      final fileName = selectedMesse == 'messe'
          ? 'Feuillet_obseques_messe.pdf'
          : 'Feuillet_obseques.pdf';

      // Ouvre l'aperçu PDF natif (permet d'imprimer, partager ou sauvegarder sur Android & Windows)
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: Text(fileName)),
            body: PdfPreview(
              build: (_) async => pdfBytes,
              pdfFileName: fileName,
              canChangeOrientation: false,
              canChangePageFormat: false,
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => isGenerating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Feuillet Obsèques - Paroisse St Joseph des Jalles    -    V1.0 ©AC 2026'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Identité du défunt & Date
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: 110,
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedTitre,
                        decoration: const InputDecoration(
                            labelText: 'Titre', border: OutlineInputBorder()),
                        items: titres
                            .map((e) =>
                            DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: (v) => setState(() => selectedTitre = v!),
                      ),
                    ),
                    SizedBox(
                      width: 210,
                      child: TextField(
                        controller: prenomCtrl,
                        decoration: const InputDecoration(
                            labelText: 'Prénom', border: OutlineInputBorder()),
                      ),
                    ),
                    SizedBox(
                      width: 210,
                      child: TextField(
                        controller: nomCtrl,
                        decoration: const InputDecoration(
                            labelText: 'NOM', border: OutlineInputBorder()),
                      ),
                    ),
                    SizedBox(
                      width: 210,
                      child: TextField(
                        controller: dateCtrl,
                        decoration: const InputDecoration(
                            labelText: 'Date', border: OutlineInputBorder()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Lieu, Célébrant, Type de célébration
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: 320,
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedEglise,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Église',
                          border: OutlineInputBorder(),
                        ),
                        items: eglises
                            .map(
                              (e) => DropdownMenuItem(
                            value: e,
                            child: Text(
                              e,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                            .toList(),
                        onChanged: (v) => setState(() => selectedEglise = v!),
                      ),
                    ),
                    SizedBox(
                      width: 180,
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedMesse,
                        decoration: const InputDecoration(
                            labelText: 'Messe / Céléb',
                            border: OutlineInputBorder()),
                        items: typesCelebration
                            .map((e) =>
                            DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: _onMesseChanged,
                      ),
                    ),
                    SizedBox(
                      width: 180,
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedCelebrant,
                        decoration: const InputDecoration(
                            labelText: 'Célébrant',
                            border: OutlineInputBorder()),
                        items: celebrants
                            .map((e) =>
                            DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: selectedMesse == 'messe'
                            ? null
                            : (v) => setState(() => selectedCelebrant = v!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Textes liturgiques
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: 150,
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedLecture,
                        decoration: const InputDecoration(
                            labelText: '1ère lecture',
                            border: OutlineInputBorder()),
                        items: lectures
                            .map((e) =>
                            DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: (v) => setState(() => selectedLecture = v!),
                      ),
                    ),
                    SizedBox(
                      width: 150,
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedPsaume,
                        decoration: const InputDecoration(
                            labelText: 'Psaume', border: OutlineInputBorder()),
                        items: psaumes
                            .map((e) =>
                            DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: (v) => setState(() => selectedPsaume = v!),
                      ),
                    ),
                    SizedBox(
                      width: 150,
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedEvangile,
                        decoration: const InputDecoration(
                            labelText: 'Évangile',
                            border: OutlineInputBorder()),
                        items: evangiles
                            .map((e) =>
                            DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: (v) => setState(() => selectedEvangile = v!),
                      ),
                    ),
                    SizedBox(
                      width: 150,
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedPU,
                        decoration: const InputDecoration(
                            labelText: 'PU', border: OutlineInputBorder()),
                        items: pus
                            .map((e) =>
                            DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: (v) => setState(() => selectedPU = v!),
                      ),
                    ),
                    SizedBox(
                      width: 150,
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedRefrain,
                        decoration: const InputDecoration(
                            labelText: 'Refrain PU',
                            border: OutlineInputBorder()),
                        items: refrains
                            .map((e) =>
                            DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: (v) => setState(() => selectedRefrain = v!),
                      ),
                    ),
                    if (selectedMesse == 'messe') ...[
                      SizedBox(
                        width: 260,
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedChantComm,
                          decoration: const InputDecoration(
                            labelText: 'Chant Comm.',
                            border: OutlineInputBorder(),
                          ),
                          items: chantsCommunion
                              .map(
                                (e) =>
                                DropdownMenuItem(value: e, child: Text(e)),
                          )
                              .toList(),
                          onChanged: (v) =>
                              setState(() => selectedChantComm = v!),
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _pickChantCommFile,
                            icon: const Icon(Icons.file_open),
                            label: Text(
                              customChantCommName ?? 'Option : Fichier chant',
                            ),
                          ),
                          if (customChantCommText != null) ...[
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: 'Revenir au chant de la liste',
                              onPressed: () => setState(() {
                                customChantCommText = null;
                                customChantCommName = null;
                              }),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 20),

                // Boutons Photo & Génération
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _pickImage,
                          icon: const Icon(Icons.photo_library),
                          label: Text(customImageName ?? 'Option : Photo'),
                        ),
                        if (customImageBytes != null) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'Revenir à la photo de l\'église',
                            onPressed: () => setState(() {
                              customImageBytes = null;
                              customImageName = null;
                            }),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _exportPuTxt,
                          icon: const Icon(Icons.description),
                          label: const Text('Exporter PU.txt'),
                        ),
                        const SizedBox(width: 12),
                        FilledButton.icon(
                          onPressed: isGenerating ? null : _onGeneratePressed,
                          icon: const Icon(Icons.picture_as_pdf),
                          label: const Text(
                            'Générer le feuillet',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}