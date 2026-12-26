import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Nöbetçi Hemşire',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final nameCtrl = TextEditingController();
  DateTime month = DateTime(2026, 12);
  final Map<int, String> shifts = {};
  String message = '';

  final quotes = [
    'Gece nöbetinde bile gülümseyen kalbin, en güzel ilaçtır.',
    'Yorgun ellerin şifa, sıcak sözün umut olur.',
    'Her nöbet, bir kalbe dokunma fırsatıdır.',
    'Sen varsan acil servis daha sakin, hastalar daha güvende.',
    'İyi ki varsın, iyi ki bu mesleği seçmişsin.',
  ];

  int get daysInMonth => DateTime(month.year, month.month + 1, 0).day;
  int count(String t) => shifts.values.where((e) => e == t).length;
  int get totalHours => count('gunduz') * 8 + count('gece') * 16 + count('tam') * 24;

  String normalize(String s) {
    var t = s.toUpperCase()
        .replaceAll('İ', 'I').replaceAll('İ', 'I')
        .replaceAll('Ş', 'S').replaceAll('Ğ', 'G')
        .replaceAll('Ü', 'U').replaceAll('Ö', 'O')
        .replaceAll('Ç', 'C')
        .replaceAll('–', '-').replaceAll('—', '-');
    t = t.replaceAll('O8', '08').replaceAll('L6', '16').replaceAll('I6', '16');
    return t;
  }

  String? codeType(String c) {
    final x = c.replaceAll(RegExp(r'[^0-9A-Z]'), '');
    if (x == '0808' || x == '88') return 'tam';
    if (x == '0817' || x == '817') return 'gunduz';
    if (x == '1608') return 'gece';
    if (x == 'NI' || x == 'BOS') return 'izin';
    return null;
  }

  Future<void> pickAndRead() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;
    setState(() => message = 'Okunuyor...');
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    final result = await recognizer.processImage(InputImage.fromFilePath(file.path));
    await recognizer.close();
    final text = normalize(result.text);

    // 1) Gun numarali resim: "24 08-08" gibi
    final dayPattern = RegExp(r'\b([1-9]|[12][0-9]|3[01])\b[^\dA-Z]{0,12}(08\s*[-.]\s*08|08\s*[-.]\s*17|16\s*[-.]\s*08|8\s*[-.]\s*17|8\s*[-.]\s*8|N\s*\.?\s*I|BOS)');
    final dayMatches = dayPattern.allMatches(text).toList();
    if (dayMatches.length >= 10) {
      setState(() {
        shifts.clear();
        for (final m in dayMatches) {
          final day = int.parse(m.group(1)!);
          final type = codeType(m.group(2)!);
          if (type != null && day <= daysInMonth) {
            if (m.group(2)!.contains('BOS')) { shifts.remove(day); }
            else { shifts[day] = type; }
          }
        }
        message = '${shifts.length} gün okundu, kontrol et.';
      });
      return;
    }

    // 2) Aylik liste: isimden sonraki kodlar
    final name = normalize(nameCtrl.text.trim());
    final firstName = name.isEmpty ? '' : name.split(' ').first;
    int start = firstName.isEmpty ? 0 : text.indexOf(firstName);
    if (start < 0) {
      setState(() => message = 'Adın listede bulunamadı. Adı kontrol et.');
      return;
    }
    final part = text.substring(start);
    final codePattern = RegExp(r'(08\s*[-.]\s*08|08\s*[-.]\s*17|16\s*[-.]\s*08|8\s*[-.]\s*17|N\s*\.?\s*I)');
    final codes = codePattern.allMatches(part).take(daysInMonth).toList();
    if (codes.isEmpty) {
      setState(() => message = 'Satırın bulundu ama kodlar okunamadı. Daha düz ve yakın çek.');
      return;
    }
    setState(() {
      shifts.clear();
      for (int i = 0; i < codes.length; i++) {
        final type = codeType(codes[i].group(1)!);
        if (type != null) shifts[i + 1] = type;
      }
      message = '${codes.length} kod okundu. Boş gün varsa kayma olabilir, kontrol et.';
    });
  }

  void tapDay(int day) {
    setState(() {
      final cur = shifts[day];
      if (cur == null) { shifts[day] = 'gunduz'; }
      else if (cur == 'gunduz') { shifts[day] = 'gece'; }
      else if (cur == 'gece') { shifts[day]
