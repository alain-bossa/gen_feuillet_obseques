import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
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
  bool showFileButtons = false;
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
    'Venez approchons nous',
    'Allez à Jésus',
    'Qui mange ma chair',
    'Le seigneur est ma lumière',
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

  static const String oraisonEtEnvoiCel = '''
Oraison et Envoi : 
  Des corbeilles seront présentes à la sortie. Si vous le souhaitez, vous pouvez manifester, par un don, votre participation à la vie matérielle de notre paroisse. L’Église en France n’a pas d’autres ressources financières que les dons des fidèles. Faire un don, c’est donner un peu de soi pour soutenir la mission de notre paroisse.''';

  static const String oraisonEtEnvoiMes = '''
Offertoire : 
  Des corbeilles vont circuler. Si vous le souhaitez, vous pouvez manifester, par un don, votre participation à la vie matérielle de notre paroisse. L’Église en France n’a pas d’autres ressources financières que les dons des fidèles. Faire un don, c’est donner un peu de soi pour soutenir la mission de notre paroisse.''';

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
  String selectedChantComm = 'Venez approchons nous';

  Uint8List? customImageBytes;
  String? customImageName;
  bool isGenerating = false;
  String? customChantCommText;
  String? customChantCommName;

  String? customLectureText;
  String? customLectureName;

  String? customPsaumeText;
  String? customPsaumeName;

  String? customEvangileText;
  String? customEvangileName;

  String? customPuText;
  String? customPuName;

  String? customRefrainText;
  String? customRefrainName;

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

  Future<Uint8List?> _tryLoadAssetBytes(String path) async {
    try {
      final data = await rootBundle.load(path);
      return data.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Widget _buildCustomTxtButton({
    required String defaultLabel,
    required String? loadedName,
    required VoidCallback onPick,
    required VoidCallback onClear,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        OutlinedButton.icon(
          onPressed: onPick,
          icon: const Icon(Icons.file_open, size: 12),
          label: Text(
            loadedName ?? defaultLabel,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
        if (loadedName != null) ...[
          const SizedBox(width: 2),
          IconButton(
            tooltip: 'Revenir à la liste',
            onPressed: onClear,
            icon: const Icon(Icons.close, size: 12),
          ),
        ],
      ],
    );
  }

  Future<void> _pickLiturgicalTxtFile({
    required void Function(String text, String fileName) onLoaded,
  }) async {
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
      onLoaded(cleaned, file.name);
    });
  }

  /// Prépare le texte de la PU avec remplacement de _iel_, _Refrain et _Prenom_
  Future<String> _buildPreparedPuText() async {
    final rawPU = customPuText ?? await _loadAssetText('$selectedPU.txt');
    final refrainContent =
        customRefrainText ?? await _loadAssetText('$selectedRefrain.txt');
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
        .replaceAll('´', "'") // accent aigu utilisé comme apostrophe
        .replaceAll('`', "'"); // accent grave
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

    final int splitIndex =
    (lines.length * leftRatio).round().clamp(1, lines.length - 1);
    final leftPart = lines.take(splitIndex).join('\n');
    final rightPart = lines.skip(splitIndex).join('\n');
    return (leftPart, rightPart);
  }

  // --- FONCTIONS EXPORT POWERPOINT (.pptx) ---
  String _xmlEscape(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  /// Convertit des millimètres en EMU (unité interne PowerPoint : 1 mm = 36000 EMU)
  int _mmToEmu(double mm) => (mm * 36000).round();

  /// Crée une zone de texte positionnée avec précision (en mm) sur la diapositive
  /// Ajoute automatiquement une mise en page en 1 ou 2 sous-colonnes avec réduction de police
  /// identique à _buildAdaptiveTwoColumnText du PDF.
  String _pptxAdaptiveTextBox({
    required int baseId,
    required String rawText,
    required double xMm,
    required double yMm,
    required double wMm,
    required double hMm,
    double singleColFontSize = 10.0,
    double twoColFontSize = 8.5,
    double minFontSize = 6.0,
    int twoColThresholdChars = 30500,
    int boldLinesCount = 0,
    bool center = false,
    String texteAssemblee = '',
  }) {
    if (rawText.trim().isEmpty) return '';

    const double mmToPt = 2.83465;
    final double maxWidthPt = wMm * mmToPt;
    final double maxHeightPt = hMm * mmToPt;

    final bool isLong =
        (rawText.length + texteAssemblee.length) >= twoColThresholdChars;

    if (!isLong) {
      final fullText =
      texteAssemblee.isNotEmpty ? '$rawText\n$texteAssemblee' : rawText;
      final double adaptedSize = _computeAdaptiveFontSize(
        text: fullText,
        maxWidth: maxWidthPt,
        maxHeight: maxHeightPt,
        initialFontSize: singleColFontSize,
        minFontSize: minFontSize,
        step: 0.25,
      );

      return _pptxTextBox(
        id: baseId,
        rawText: rawText,
        xMm: xMm,
        yMm: yMm,
        wMm: wMm,
        hMm: hMm,
        fontSizePt: adaptedSize,
        boldLinesCount: boldLinesCount,
        center: center,
        texteAssemblee: texteAssemblee,
      );
    }

    const double colGapMm = 3.5;
    final double subColWidthMm = (wMm - colGapMm) / 2;
    final double subColWidthPt = subColWidthMm * mmToPt;

    final lines = rawText.split('\n');
    final int mid = (lines.length / 2).ceil();
    final String leftText = lines.take(mid).join('\n');
    final String rightText = lines.skip(mid).join('\n');

    final String fullLeftText =
    texteAssemblee.isNotEmpty ? '$leftText\n$texteAssemblee' : leftText;

    final double leftFontSize = _computeAdaptiveFontSize(
      text: fullLeftText,
      maxWidth: subColWidthPt,
      maxHeight: maxHeightPt,
      initialFontSize: twoColFontSize,
      minFontSize: minFontSize,
      step: 0.25,
    );
    final double rightFontSize = _computeAdaptiveFontSize(
      text: rightText,
      maxWidth: subColWidthPt,
      maxHeight: maxHeightPt,
      initialFontSize: twoColFontSize,
      minFontSize: minFontSize,
      step: 0.25,
    );
    final double unifiedFontSize =
    leftFontSize < rightFontSize ? leftFontSize : rightFontSize;

    final leftBox = _pptxTextBox(
      id: baseId,
      rawText: leftText,
      xMm: xMm,
      yMm: yMm,
      wMm: subColWidthMm,
      hMm: hMm,
      fontSizePt: unifiedFontSize,
      boldLinesCount: boldLinesCount,
      texteAssemblee: texteAssemblee,
    );

    final rightBox = _pptxTextBox(
      id: baseId + 100,
      rawText: rightText,
      xMm: xMm + subColWidthMm + colGapMm,
      yMm: yMm,
      wMm: subColWidthMm,
      hMm: hMm,
      fontSizePt: unifiedFontSize,
      boldLinesCount: 0,
    );

    return '$leftBox\n$rightBox';
  }

  /// Crée une zone de texte positionnée avec précision (en mm) sur la diapositive
  String _pptxTextBox({
    required int id,
    required String rawText,
    required double xMm,
    required double yMm,
    required double wMm,
    required double hMm,
    double fontSizePt = 10.0,
    int boldLinesCount = 0,
    bool center = false,
    String texteAssemblee = '',
  }) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) return '';

    final x = _mmToEmu(xMm);
    final y = _mmToEmu(yMm);
    final cx = _mmToEmu(wMm);
    final cy = _mmToEmu(hMm);
    final sz = (fontSizePt * 100).round();
    final alignAttr = center ? ' algn="ctr"' : ' algn="l"';
    final lines = trimmed.split('\n');
    final pBuffer = StringBuffer();

    for (int i = 0; i < lines.length; i++) {
      final isBold =
          i < boldLinesCount || (i == 0 && texteAssemblee.isNotEmpty);
      final boldAttr = isBold ? ' b="1"' : ' b="0"';
      pBuffer.writeln('''
        <a:p>
          <a:pPr$alignAttr>
            <a:spcBef><a:spcPts val="0"/></a:spcBef>
            <a:spcAft><a:spcPts val="100"/></a:spcAft>
          </a:pPr>
          <a:r>
            <a:rPr lang="fr-FR" sz="$sz"$boldAttr dirty="0">
              <a:latin typeface="Calibri"/>
            </a:rPr>
            <a:t>${_xmlEscape(lines[i])}</a:t>
          </a:r>
        </a:p>''');

      if (i == 0 && texteAssemblee.isNotEmpty) {
        final italicSz = ((fontSizePt - 1.0) * 100).round();
        pBuffer.writeln('''
        <a:p>
          <a:pPr$alignAttr>
            <a:spcBef><a:spcPts val="0"/></a:spcBef>
            <a:spcAft><a:spcPts val="100"/></a:spcAft>
          </a:pPr>
          <a:r>
            <a:rPr lang="fr-FR" sz="$italicSz" i="1" dirty="0">
              <a:latin typeface="Calibri"/>
            </a:rPr>
            <a:t>${_xmlEscape(texteAssemblee)}</a:t>
          </a:r>
        </a:p>''');
      }
    }

    return '''
    <p:sp>
      <p:nvSpPr>
        <p:cNvPr id="$id" name="TextBox $id"/>
        <p:cNvSpPr txBox="1"/>
        <p:nvPr/>
      </p:nvSpPr>
      <p:spPr>
        <a:xfrm>
          <a:off x="$x" y="$y"/>
          <a:ext cx="$cx" cy="$cy"/>
        </a:xfrm>
        <a:prstGeom prst="rect"><a:avLst/></a:prstGeom>
        <a:noFill/>
      </p:spPr>
      <p:txBody>
        <a:bodyPr wrap="square" lIns="18000" tIns="9000" rIns="18000" bIns="9000" anchor="t">
          <a:normAutofit/>
        </a:bodyPr>
        <a:lstStyle/>
        ${pBuffer.toString()}
      </p:txBody>
    </p:sp>''';
  }

  /// Crée une image positionnée avec précision (en mm) sur la diapositive
  String _pptxPicture({
    required int id,
    required String rId,
    required double xMm,
    required double yMm,
    required double wMm,
    required double hMm,
  }) {
    final x = _mmToEmu(xMm);
    final y = _mmToEmu(yMm);
    final cx = _mmToEmu(wMm);
    final cy = _mmToEmu(hMm);

    return '''
    <p:pic>
      <p:nvPicPr>
        <p:cNvPr id="$id" name="Picture $id"/>
        <p:cNvPicPr><a:picLocks noChangeAspect="1"/></p:cNvPicPr>
        <p:nvPr/>
      </p:nvPicPr>
      <p:blipFill>
        <a:blip r:embed="$rId"/>
        <a:stretch><a:fillRect/></a:stretch>
      </p:blipFill>
      <p:spPr>
        <a:xfrm>
          <a:off x="$x" y="$y"/>
          <a:ext cx="$cx" cy="$cy"/>
        </a:xfrm>
        <a:prstGeom prst="rect"><a:avLst/></a:prstGeom>
      </p:spPr>
    </p:pic>''';
  }

  /// Ligne verticale centrale de pliage (x = 148.5 mm)
  String _pptxFoldLine(int id) {
    final x = _mmToEmu(148.5);
    final y = _mmToEmu(8);
    final cy = _mmToEmu(194);
    return '''
    <p:cxnSp>
      <p:nvCxnSpPr>
        <p:cNvPr id="$id" name="Pli $id"/>
        <p:cNvCxnSpPr/>
        <p:nvPr/>
      </p:nvCxnSpPr>
      <p:spPr>
        <a:xfrm>
          <a:off x="$x" y="$y"/>
          <a:ext cx="0" cy="$cy"/>
        </a:xfrm>
        <a:prstGeom prst="line"><a:avLst/></a:prstGeom>
        <a:ln w="6350">
          <a:solidFill><a:srgbClr val="B0B0B0"/></a:solidFill>
          <a:prstDash val="dash"/>
        </a:ln>
      </p:spPr>
    </p:cxnSp>''';
  }

  String _wrapSlideXml(String shapesXml) {
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:sld xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"
       xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"
       xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main">
  <p:cSld>
    <p:spTree>
      <p:nvGrpSpPr>
        <p:cNvPr id="1" name=""/>
        <p:cNvGrpSpPr/>
        <p:nvPr/>
      </p:nvGrpSpPr>
      <p:grpSpPr>
        <a:xfrm>
          <a:off x="0" y="0"/>
          <a:ext cx="0" cy="0"/>
          <a:chOff x="0" y="0"/>
          <a:chExt cx="0" cy="0"/>
        </a:xfrm>
      </p:grpSpPr>
      $shapesXml
    </p:spTree>
  </p:cSld>
  <p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr>
</p:sld>''';
  }

  Future<Uint8List> _buildPptxBytes() async {
    final intentionTxt = await _loadAssetText('$selectedEglise.txt');
    final cel1 = await _loadAssetText('${selectedCelebrant}1.txt');
    final cel2 = await _loadAssetText('${selectedCelebrant}2.txt');
    final cel3 = await _loadAssetText('${selectedCelebrant}3.txt');
    final cel4 = await _loadAssetText('${selectedCelebrant}4.txt');
    final cel5 = await _loadAssetText('${selectedCelebrant}5.txt');
    final lectureTxt =
        customLectureText ?? await _loadAssetText('$selectedLecture.txt');
    final psaumeTxt =
        customPsaumeText ?? await _loadAssetText('$selectedPsaume.txt');
    final evangileTxt =
        customEvangileText ?? await _loadAssetText('$selectedEvangile.txt');
    final refrainTxt =
        customRefrainText ?? await _loadAssetText('$selectedRefrain.txt');
    final chantCommTxt = selectedMesse == 'messe'
        ? (customChantCommText ?? await _loadAssetText('$selectedChantComm.txt'))
        : '';

    final celleOuCelui = selectedTitre == 'Mme' ? 'celle' : 'celui';
    final priereLitanique = '''
Prière litanique
  Accueille près de toi $celleOuCelui que nous aimons.''';

    final (evangileLeftTxt, evangileRightTxt) = selectedMesse == 'messe'
        ? _splitEvangileLines(evangileTxt, leftRatio: 0.54)
        : ('', '');

    final archive = Archive();
    int mediaCounter = 1;

    Future<String?> addMedia(Uint8List? bytes, String ext) async {
      if (bytes == null || bytes.isEmpty) return null;
      final fileName = 'image${mediaCounter++}.$ext';
      archive.addFile(ArchiveFile('ppt/media/$fileName', bytes.length, bytes));
      return fileName;
    }

    final Uint8List? egliseBytes = customImageBytes ??
        await _tryLoadAssetBytes('assets/donnees/$selectedEglise.jpg');
    final egliseExt = (customImageName != null &&
        customImageName!.toLowerCase().endsWith('.png'))
        ? 'png'
        : 'jpeg';

    final mediaEglise = await addMedia(egliseBytes, egliseExt);
    final mediaNotrePere = await addMedia(
      await _tryLoadAssetBytes('assets/donnees/notre_pere.jpg'),
      'jpeg',
    );
    final mediaJeVousSalue = await addMedia(
      await _tryLoadAssetBytes('assets/donnees/je_vous_salue_marie.jpg'),
      'jpeg',
    );
    final mediaAcclamation = await addMedia(
      await _tryLoadAssetBytes('assets/donnees/acclamation_evangile.jpg'),
      'jpeg',
    );

    // --- DIAPOSITIVE 1 (A4 Paysage : 297 mm x 210 mm) ---
    final slide1Rels = StringBuffer();
    final slide1Shapes = StringBuffer()..writeln(_pptxFoldLine(2));
    int s1RelId = 2;

    if (mediaNotrePere != null) {
      final rId = 'rId${s1RelId++}';
      slide1Rels.writeln(
          '<Relationship Id="$rId" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="../media/$mediaNotrePere"/>');
      slide1Shapes.writeln(_pptxPicture(
          id: 10, rId: rId, xMm: 118, yMm: 10, wMm: 22, hMm: 27));
    }
    if (mediaJeVousSalue != null) {
      final rId = 'rId${s1RelId++}';
      slide1Rels.writeln(
          '<Relationship Id="$rId" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="../media/$mediaJeVousSalue"/>');
      slide1Shapes.writeln(_pptxPicture(
          id: 11, rId: rId, xMm: 118, yMm: 98, wMm: 22, hMm: 27));
    }
    if (mediaEglise != null) {
      final rId = 'rId${s1RelId++}';
      slide1Rels.writeln(
          '<Relationship Id="$rId" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="../media/$mediaEglise"/>');
      slide1Shapes.writeln(_pptxPicture(
          id: 12, rId: rId, xMm: 256, yMm: 8, wMm: 32, hMm: 28));
    }

    // Volet gauche Slide 1
    slide1Shapes
      ..writeln(_pptxAdaptiveTextBox(
        baseId: 20,
        rawText: notrePereTxt,
        xMm: 8,
        yMm: 8,
        wMm: mediaNotrePere != null ? 108 : 133,
        hMm: 60,
        singleColFontSize: 10.0,
        minFontSize: 6.5,
        boldLinesCount: 1,
      ))
      ..writeln(_pptxAdaptiveTextBox(
        baseId: 21,
        rawText: tempsDePrierePerso,
        xMm: 8,
        yMm: 70,
        wMm: 133,
        hMm: 17,
        singleColFontSize: 8.0,
        minFontSize: 6.0,
        boldLinesCount: 1,
      ))
      ..writeln(_pptxAdaptiveTextBox(
        baseId: 22,
        rawText: priereLitanique,
        xMm: 8,
        yMm: 88,
        wMm: 133,
        hMm: 14,
        singleColFontSize: 9.5,
        minFontSize: 6.5,
        boldLinesCount: 1,
      ))
      ..writeln(_pptxAdaptiveTextBox(
        baseId: 23,
        rawText: jeVousSalueMarieTxt,
        xMm: 8,
        yMm: 103,
        wMm: mediaJeVousSalue != null ? 108 : 133,
        hMm: 50,
        singleColFontSize: 10.0,
        minFontSize: 6.5,
        boldLinesCount: 1,
      ));

    if (selectedMesse == 'celebration') {
      slide1Shapes.writeln(_pptxAdaptiveTextBox(
        baseId: 24,
        rawText: oraisonEtEnvoiCel,
        xMm: 8,
        yMm: 154,
        wMm: 133,
        hMm: 26,
        singleColFontSize: 8.0,
        minFontSize: 5.5,
        boldLinesCount: 1,
      ));
    }

    slide1Shapes
      ..writeln(_pptxAdaptiveTextBox(
        baseId: 25,
        rawText: cel4,
        xMm: 8,
        yMm: 181,
        wMm: 133,
        hMm: 13,
        singleColFontSize: 9.0,
        minFontSize: 6.5,
      ))
      ..writeln(_pptxAdaptiveTextBox(
        baseId: 26,
        rawText: intentionTxt,
        xMm: 8,
        yMm: 194,
        wMm: 133,
        hMm: 12,
        singleColFontSize: 7.5,
        minFontSize: 5.5,
      ));

    // Volet droit Slide 1
    slide1Shapes
      ..writeln(_pptxTextBox(
        id: 30,
        rawText:
        'Eglise $selectedEglise\n${prenomCtrl.text.trim()}  ${nomCtrl.text.trim().toUpperCase()}\n${dateCtrl.text.trim()}',
        xMm: 156,
        yMm: 8,
        wMm: mediaEglise != null ? 98 : 133,
        hMm: 28,
        fontSizePt: 12.0,
        boldLinesCount: 2,
        center: true,
      ))
      ..writeln(_pptxAdaptiveTextBox(
        baseId: 31,
        rawText: cel1,
        xMm: 156,
        yMm: 37,
        wMm: 133,
        hMm: 27,
        singleColFontSize: 8.0,
        minFontSize: 6.0,
      ))
      ..writeln(_pptxAdaptiveTextBox(
        baseId: 32,
        rawText: '''Rite pénitentiel:
Seigneur, prends pitié de nous
Ô Christ, prends pitié de nous
Seigneur, prends pitié de nous''',
        xMm: 156,
        yMm: 65,
        wMm: 133,
        hMm: 22,
        singleColFontSize: 9.5,
        minFontSize: 6.5,
        boldLinesCount: 1,
      ))
      ..writeln(_pptxAdaptiveTextBox(
        baseId: 33,
        rawText: lectureTxt,
        xMm: 156,
        yMm: 88,
        wMm: 133,
        hMm: 100,
        singleColFontSize: 10.5,
        twoColFontSize: 8.5,
        minFontSize: 6.0,
        twoColThresholdChars: 1200,
        boldLinesCount: 1,
      ))
      ..writeln(_pptxAdaptiveTextBox(
        baseId: 34,
        rawText: cel5,
        xMm: 156,
        yMm: 189,
        wMm: 133,
        hMm: 16,
        singleColFontSize: 8.0,
        minFontSize: 6.0,
      ));

    // --- DIAPOSITIVE 2 ---
    final slide2Rels = StringBuffer();
    final slide2Shapes = StringBuffer()..writeln(_pptxFoldLine(2));
    int s2RelId = 2;

    if (mediaAcclamation != null) {
      final rId = 'rId${s2RelId++}';
      slide2Rels.writeln(
          '<Relationship Id="$rId" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="../media/$mediaAcclamation"/>');
      slide2Shapes.writeln(_pptxPicture(
          id: 10,
          rId: rId,
          xMm: 118,
          yMm: selectedMesse == 'messe' ? 76 : 146,
          wMm: 21,
          hMm: 21));
    }

    if (selectedMesse == 'celebration') {
      slide2Shapes
        ..writeln(_pptxAdaptiveTextBox(
          baseId: 20,
          rawText: psaumeTxt,
          xMm: 8,
          yMm: 8,
          wMm: 133,
          hMm: 136,
          singleColFontSize: 10.5,
          twoColFontSize: 8.5,
          minFontSize: 6.0,
          twoColThresholdChars: 1200,
          boldLinesCount: 3,
        ))
        ..writeln(_pptxAdaptiveTextBox(
          baseId: 21,
          rawText: acclamationEvangile,
          xMm: 8,
          yMm: 146,
          wMm: mediaAcclamation != null ? 108 : 133,
          hMm: 22,
          singleColFontSize: 10.0,
          minFontSize: 6.5,
          boldLinesCount: 1,
        ))
        ..writeln(_pptxAdaptiveTextBox(
          baseId: 22,
          rawText: cel2,
          xMm: 8,
          yMm: 170,
          wMm: 133,
          hMm: 28,
          singleColFontSize: 9.5,
          minFontSize: 6.5,
        ))
        ..writeln(_pptxAdaptiveTextBox(
          baseId: 30,
          rawText: evangileTxt,
          xMm: 156,
          yMm: 8,
          wMm: 133,
          hMm: 146,
          singleColFontSize: 10.5,
          twoColFontSize: 8.5,
          minFontSize: 6.0,
          twoColThresholdChars: 1200,
          boldLinesCount: 1,
          texteAssemblee: '    Assemblée : Gloire à Toi Seigneur',
        ))
        ..writeln(_pptxAdaptiveTextBox(
          baseId: 31,
          rawText: cel3,
          xMm: 156,
          yMm: 156,
          wMm: 133,
          hMm: 18,
          singleColFontSize: 9.0,
          minFontSize: 6.5,
        ))
        ..writeln(_pptxAdaptiveTextBox(
          baseId: 32,
          rawText: refrainTxt,
          xMm: 156,
          yMm: 176,
          wMm: 133,
          hMm: 24,
          singleColFontSize: 9.0,
          minFontSize: 6.5,
          boldLinesCount: 1,
        ));
    } else {
      // Mode 'messe'
      slide2Shapes
        ..writeln(_pptxAdaptiveTextBox(
          baseId: 20,
          rawText: psaumeTxt,
          xMm: 8,
          yMm: 8,
          wMm: 133,
          hMm: 66,
          singleColFontSize: 10.0,
          twoColFontSize: 8.5,
          minFontSize: 6.0,
          twoColThresholdChars: 400,
          boldLinesCount: 3,
        ))
        ..writeln(_pptxAdaptiveTextBox(
          baseId: 21,
          rawText: acclamationEvangile,
          xMm: 8,
          yMm: 76,
          wMm: mediaAcclamation != null ? 108 : 133,
          hMm: 18,
          singleColFontSize: 9.5,
          minFontSize: 6.5,
          boldLinesCount: 1,
        ))
        ..writeln(_pptxAdaptiveTextBox(
          baseId: 22,
          rawText: cel2,
          xMm: 8,
          yMm: 96,
          wMm: 133,
          hMm: 22,
          singleColFontSize: 9.0,
          minFontSize: 6.5,
        ))
        ..writeln(_pptxAdaptiveTextBox(
          baseId: 23,
          rawText: evangileLeftTxt,
          xMm: 8,
          yMm: 120,
          wMm: 133,
          hMm: 84,
          singleColFontSize: 10.0,
          twoColFontSize: 8.5,
          minFontSize: 6.0,
          twoColThresholdChars: 750,
          boldLinesCount: 1,
          texteAssemblee: '    Assemblée : Gloire à Toi Seigneur',
        ))
        ..writeln(_pptxAdaptiveTextBox(
          baseId: 30,
          rawText: evangileRightTxt,
          xMm: 156,
          yMm: 8,
          wMm: 133,
          hMm: 52,
          singleColFontSize: 10.0,
          twoColFontSize: 8.5,
          minFontSize: 6.0,
          twoColThresholdChars: 600,
          boldLinesCount: 0,
        ))
        ..writeln(_pptxAdaptiveTextBox(
          baseId: 31,
          rawText: cel3,
          xMm: 156,
          yMm: 61,
          wMm: 133,
          hMm: 13,
          singleColFontSize: 8.5,
          minFontSize: 6.0,
        ))
        ..writeln(_pptxAdaptiveTextBox(
          baseId: 32,
          rawText: refrainTxt,
          xMm: 156,
          yMm: 75,
          wMm: 133,
          hMm: 14,
          singleColFontSize: 8.5,
          minFontSize: 6.0,
          boldLinesCount: 1,
        ))
        ..writeln(_pptxAdaptiveTextBox(
          baseId: 36,
          rawText: oraisonEtEnvoiMes,
          xMm: 156,
          yMm: 90,
          wMm: 133,
          hMm: 24,
          singleColFontSize: 7.5,
          minFontSize: 5.5,
          boldLinesCount: 1,
        ))
        ..writeln(_pptxAdaptiveTextBox(
          baseId: 33,
          rawText: Sanctus,
          xMm: 156,
          yMm: 115,
          wMm: 133,
          hMm: 18,
          singleColFontSize: 7.0,
          minFontSize: 5.5,
          boldLinesCount: 1,
        ))
        ..writeln(_pptxAdaptiveTextBox(
          baseId: 34,
          rawText: AgnusDei,
          xMm: 156,
          yMm: 134,
          wMm: 133,
          hMm: 16,
          singleColFontSize: 7.0,
          minFontSize: 5.5,
          boldLinesCount: 1,
        ))
        ..writeln(_pptxAdaptiveTextBox(
          baseId: 35,
          rawText: chantCommTxt,
          xMm: 156,
          yMm: 151,
          wMm: 133,
          hMm: 53,
          singleColFontSize: 9.5,
          twoColFontSize: 8.0,
          minFontSize: 5.5,
          twoColThresholdChars: 350,
          boldLinesCount: 1,
        ));
    }

    void addXml(String path, String xml) {
      final bytes = utf8.encode(xml);
      archive.addFile(ArchiveFile(path, bytes.length, bytes));
    }

    addXml('[Content_Types].xml', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Default Extension="jpeg" ContentType="image/jpeg"/>
  <Default Extension="jpg" ContentType="image/jpeg"/>
  <Default Extension="png" ContentType="image/png"/>
  <Override PartName="/ppt/presentation.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.presentation.main+xml"/>
  <Override PartName="/ppt/slides/slide1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slide+xml"/>
  <Override PartName="/ppt/slides/slide2.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slide+xml"/>
  <Override PartName="/ppt/slideLayouts/slideLayout1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideLayout+xml"/>
  <Override PartName="/ppt/slideMasters/slideMaster1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideMaster+xml"/>
  <Override PartName="/ppt/theme/theme1.xml" ContentType="application/vnd.openxmlformats-officedocument.theme+xml"/>
</Types>''');

    addXml('_rels/.rels', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="ppt/presentation.xml"/>
</Relationships>''');

    addXml('ppt/presentation.xml', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:presentation xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"
                xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"
                xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main">
  <p:sldMasterIdLst><p:sldMasterId id="2147483648" r:id="rId1"/></p:sldMasterIdLst>
  <p:sldIdLst>
    <p:sldId id="256" r:id="rId2"/>
    <p:sldId id="257" r:id="rId3"/>
  </p:sldIdLst>
  <p:sldSz cx="10692000" cy="7560000" type="A4"/>
  <p:notesSz cx="7560000" cy="10692000"/>
</p:presentation>''');

    addXml('ppt/_rels/presentation.xml.rels', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="slideMasters/slideMaster1.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slide" Target="slides/slide1.xml"/>
  <Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slide" Target="slides/slide2.xml"/>
</Relationships>''');

    addXml('ppt/slides/slide1.xml', _wrapSlideXml(slide1Shapes.toString()));
    addXml('ppt/slides/_rels/slide1.xml.rels', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" Target="../slideLayouts/slideLayout1.xml"/>
  ${slide1Rels.toString()}
</Relationships>''');

    addXml('ppt/slides/slide2.xml', _wrapSlideXml(slide2Shapes.toString()));
    addXml('ppt/slides/_rels/slide2.xml.rels', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" Target="../slideLayouts/slideLayout1.xml"/>
  ${slide2Rels.toString()}
</Relationships>''');

    addXml('ppt/slideLayouts/slideLayout1.xml', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:sldLayout xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"
             xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"
             xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main" type="blank">
  <p:cSld name="Blank"><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr/></p:spTree></p:cSld>
</p:sldLayout>''');

    addXml('ppt/slideLayouts/_rels/slideLayout1.xml.rels', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="../slideMasters/slideMaster1.xml"/>
</Relationships>''');

    addXml('ppt/slideMasters/slideMaster1.xml', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:sldMaster xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"
             xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"
             xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main">
  <p:cSld><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr/></p:spTree></p:cSld>
  <p:clrMap bg1="lt1" tx1="dk1" bg2="lt2" tx2="dk2" accent1="accent1" accent2="accent2" accent3="accent3" accent4="accent4" accent5="accent5" accent6="accent6" hlink="hlink" folHlink="folHlink"/>
  <p:sldLayoutIdLst><p:sldLayoutId id="2147483649" r:id="rId1"/></p:sldLayoutIdLst>
</p:sldMaster>''');

    addXml('ppt/slideMasters/_rels/slideMaster1.xml.rels', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" Target="../slideLayouts/slideLayout1.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/theme" Target="../theme/theme1.xml"/>
</Relationships>''');

    addXml('ppt/theme/theme1.xml', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<a:theme xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" name="Simple">
  <a:themeElements>
    <a:clrScheme name="Simple">
      <a:dk1><a:srgbClr val="000000"/></a:dk1><a:lt1><a:srgbClr val="FFFFFF"/></a:lt1>
      <a:dk2><a:srgbClr val="1F497D"/></a:dk2><a:lt2><a:srgbClr val="EEECE1"/></a:lt2>
      <a:accent1><a:srgbClr val="4F81BD"/></a:accent1><a:accent2><a:srgbClr val="C0504D"/></a:accent2>
      <a:accent3><a:srgbClr val="9BBB59"/></a:accent3><a:accent4><a:srgbClr val="8064A2"/></a:accent4>
      <a:accent5><a:srgbClr val="4BACC6"/></a:accent5><a:accent6><a:srgbClr val="F79646"/></a:accent6>
      <a:hlink><a:srgbClr val="0000FF"/></a:hlink><a:folHlink><a:srgbClr val="800080"/></a:folHlink>
    </a:clrScheme>
    <a:fontScheme name="Simple">
      <a:majorFont><a:latin typeface="Calibri"/><a:ea typeface=""/><a:cs typeface=""/></a:majorFont>
      <a:minorFont><a:latin typeface="Calibri"/><a:ea typeface=""/><a:cs typeface=""/></a:minorFont>
    </a:fontScheme>
    <a:fmtScheme name="Simple">
      <a:fillStyleLst><a:solidFill><a:schemeClr val="phClr"/></a:solidFill><a:solidFill><a:schemeClr val="phClr"/></a:solidFill><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:fillStyleLst>
      <a:lnStyleLst><a:ln w="9525"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:ln><a:ln w="9525"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:ln><a:ln w="9525"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:ln></a:lnStyleLst>
      <a:effectStyleLst><a:effectStyle><a:effectLst/></a:effectStyle><a:effectStyle><a:effectLst/></a:effectStyle><a:effectStyle><a:effectLst/></a:effectStyle></a:effectStyleLst>
      <a:bgFillStyleLst><a:solidFill><a:schemeClr val="phClr"/></a:solidFill><a:solidFill><a:schemeClr val="phClr"/></a:solidFill><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:bgFillStyleLst>
    </a:fmtScheme>
  </a:themeElements>
</a:theme>''');

    final encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded!);
  }

  Future<void> _exportPptx() async {
    setState(() => isGenerating = true);
    try {
      final bytes = await _buildPptxBytes();
      final nomClean = nomCtrl.text.trim().replaceAll(' ', '_');
      final fileName = nomClean.isEmpty
          ? (selectedMesse == 'messe'
          ? 'Feuillet_obseques_messe.pptx'
          : 'Feuillet_obseques.pptx')
          : 'Feuillet_$nomClean.pptx';

      await Printing.sharePdf(
        bytes: bytes,
        filename: fileName,
      );
    } finally {
      if (mounted) setState(() => isGenerating = false);
    }
  }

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
    final lectureTxt =
        customLectureText ?? await _loadAssetText('$selectedLecture.txt');
    final psaumeTxt =
        customPsaumeText ?? await _loadAssetText('$selectedPsaume.txt');
    final evangileTxt =
        customEvangileText ?? await _loadAssetText('$selectedEvangile.txt');
    final refrainTxt =
        customRefrainText ?? await _loadAssetText('$selectedRefrain.txt');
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
  Accueille près de toi $celleOuCelui que nous aimons.''';

    const pageFormat = PdfPageFormat(841.89, 600, marginAll: 24);
    const double colWidth = (841.89 - 48 - 24) / 2;
    const double zoneWidth = colWidth - 20;
    const double contentWidth = colWidth - 10;
    const double gap = 8;
    final double headerTextWidth = (contentWidth - gap) * (2 / 3);
    final double headerImageWidth = contentWidth - headerTextWidth - gap;

    final (evangileLeftTxt, evangileRightTxt) = selectedMesse == 'messe'
        ? _splitEvangileLines(evangileTxt, leftRatio: 0.54)
        : ('', '');

    final baseTheme = pw.ThemeData.withFont(
      base: fontRegular,
      bold: fontBold,
      italic: fontItalic,
    );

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
                      maxHeight: 170,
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
                      maxHeight: 145,
                      imageWidth: 62,
                      imageHeight: 78,
                      initialFontSize: 10.0,
                      boldLinesCount: 1,
                    ),
                    if (selectedMesse == 'celebration') ...[
                      pw.SizedBox(height: 12),
                      _buildFlowZone(
                        rawText: _normalizePdfApostrophes(oraisonEtEnvoiCel),
                        maxWidth: zoneWidth,
                        maxHeight: 85,
                        initialFontSize: 8,
                        boldLinesCount: 1,
                      ),
                    ],
                    pw.SizedBox(height: 12),
                    _buildFlowZone(
                      rawText: cel4,
                      maxWidth: zoneWidth,
                      maxHeight: 80,
                      initialFontSize: 9.5,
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

    pdf.addPage(
      pw.Page(
        pageFormat: pageFormat,
        theme: baseTheme,
        build: (context) {
          return pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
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
                          maxHeight: 170,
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
                        maxHeight: 30,
                        initialFontSize: 9.0,
                      ),
                      pw.SizedBox(height: 8),
                      _buildFlowZone(
                        rawText: refrainTxt,
                        maxWidth: zoneWidth,
                        maxHeight: 30,
                        initialFontSize: 9,
                        boldLinesCount: 1,
                      ),
                      if (selectedMesse == 'messe') ...[
                        pw.SizedBox(height: 6),
                        _buildFlowZone(
                          rawText: _normalizePdfApostrophes(oraisonEtEnvoiMes),
                          maxWidth: zoneWidth,
                          maxHeight: 45,
                          initialFontSize: 7,
                          boldLinesCount: 1,
                        ),
                        pw.SizedBox(height: 6),
                        _buildFlowZone(
                          rawText: Sanctus,
                          maxWidth: zoneWidth,
                          maxHeight: 55,
                          initialFontSize: 7,
                          boldLinesCount: 1,
                        ),
                        pw.SizedBox(height: 6),
                        _buildFlowZone(
                          rawText: AgnusDei,
                          maxWidth: zoneWidth,
                          maxHeight: 45,
                          initialFontSize: 7,
                          boldLinesCount: 1,
                        ),
                        pw.SizedBox(height: 8),
                        _buildAdaptiveTwoColumnText(
                          rawText: _normalizePdfApostrophes(chantCommTxt),
                          totalWidth: zoneWidth,
                          maxHeight: 145,
                          singleColFontSize: 10.5,
                          twoColFontSize: 9.0,
                          minFontSize: 6.0,
                          twoColThresholdChars: 300,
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
        title: const Text(
            'Feuillet Obsèques - Paroisse St Joseph des Jalles    -    V1.1 ©AC 2026'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                              customChantCommName ?? 'Fichier chant',
                              style: const TextStyle(
                                fontSize: 12,
                                fontStyle: FontStyle.italic,
                              ),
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
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => showFileButtons = !showFileButtons),
                    icon: Icon(
                        showFileButtons ? Icons.expand_less : Icons.folder_open,
                        size: 18),
                    label: Text(
                      showFileButtons
                          ? 'Masquer choix fichiers'
                          : 'Choix fichiers',
                      style: const TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ),
                if (showFileButtons) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _buildCustomTxtButton(
                        defaultLabel: 'Fichier 1ère lecture',
                        loadedName: customLectureName,
                        onPick: () => _pickLiturgicalTxtFile(
                          onLoaded: (txt, name) {
                            customLectureText = txt;
                            customLectureName = name;
                          },
                        ),
                        onClear: () => setState(() {
                          customLectureText = null;
                          customLectureName = null;
                        }),
                      ),
                      _buildCustomTxtButton(
                        defaultLabel: 'Fichier Psaume',
                        loadedName: customPsaumeName,
                        onPick: () => _pickLiturgicalTxtFile(
                          onLoaded: (txt, name) {
                            customPsaumeText = txt;
                            customPsaumeName = name;
                          },
                        ),
                        onClear: () => setState(() {
                          customPsaumeText = null;
                          customPsaumeName = null;
                        }),
                      ),
                      _buildCustomTxtButton(
                        defaultLabel: 'Fichier Évangile',
                        loadedName: customEvangileName,
                        onPick: () => _pickLiturgicalTxtFile(
                          onLoaded: (txt, name) {
                            customEvangileText = txt;
                            customEvangileName = name;
                          },
                        ),
                        onClear: () => setState(() {
                          customEvangileText = null;
                          customEvangileName = null;
                        }),
                      ),
                      _buildCustomTxtButton(
                        defaultLabel: 'Fichier PU',
                        loadedName: customPuName,
                        onPick: () => _pickLiturgicalTxtFile(
                          onLoaded: (txt, name) {
                            customPuText = txt;
                            customPuName = name;
                          },
                        ),
                        onClear: () => setState(() {
                          customPuText = null;
                          customPuName = null;
                        }),
                      ),
                      _buildCustomTxtButton(
                        defaultLabel: 'Fichier Refrain',
                        loadedName: customRefrainName,
                        onPick: () => _pickLiturgicalTxtFile(
                          onLoaded: (txt, name) {
                            customRefrainText = txt;
                            customRefrainName = name;
                          },
                        ),
                        onClear: () => setState(() {
                          customRefrainText = null;
                          customRefrainName = null;
                        }),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),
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
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _exportPuTxt,
                          icon: const Icon(Icons.description),
                          label: const Text('2. Export PU.txt'),
                        ),
                        OutlinedButton.icon(
                          onPressed: isGenerating ? null : _exportPptx,
                          icon: const Icon(Icons.slideshow),
                          label: const Text('1. Export PowerPoint'),
                        ),
                        FilledButton.icon(
                          onPressed: isGenerating ? null : _onGeneratePressed,
                          icon: const Icon(Icons.picture_as_pdf),
                          label: const Text(
                            '1. Générer le feuillet',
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