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
      else if (cur == 'gece') { shifts[day] = 'tam'; }
      else if (cur == 'tam') { shifts[day] = 'izin'; }
      else { shifts.remove(day); }
    });
  }

  Color colorOf(String? t) {
    if (t == 'gunduz') return Colors.amber.shade300;
    if (t == 'gece') return Colors.red.shade400;
    if (t == 'tam') return Colors.purple.shade300;
    if (t == 'izin') return Colors.green.shade300;
    return Colors.grey.shade100;
  }

  String labelOf(String? t) {
    if (t == 'gunduz') return '08-17';
    if (t == 'gece') return '16-08';
    if (t == 'tam') return '08-08';
    if (t == 'izin') return 'N.İ';
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final firstWeekday = DateTime(month.year, month.month, 1).weekday;
    final quote = quotes[DateTime.now().day % quotes.length];
    const monthNames = ['Ocak','Şubat','Mart','Nisan','Mayıs','Haziran','Temmuz','Ağustos','Eylül','Ekim','Kasım','Aralık'];
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5F7),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: Colors.teal, borderRadius: BorderRadius.circular(20)),
              child: Row(children: [
                const CircleAvatar(backgroundColor: Colors.white, child: Icon(Icons.local_hospital, color: Colors.teal)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Nöbetçi Hemşire', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                  Text('${monthNames[month.month - 1]} ${month.year} - Acil Servis', style: const TextStyle(color: Colors.white70)),
                ])),
                const Icon(Icons.notifications, color: Colors.white),
              ]),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.pink.shade50, borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                const Icon(Icons.favorite, color: Colors.pink),
                const SizedBox(width: 10),
                Expanded(child: Text(quote, style: const TextStyle(fontStyle: FontStyle.italic))),
              ]),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                hintText: 'Adın Soyadın (örn: Feride Bozkurt)',
                filled: true, fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => setState(() { month = DateTime(month.year, month.month - 1); shifts.clear(); })),
                  Text('${monthNames[month.month - 1]} ${month.year}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => setState(() { month = DateTime(month.year, month.month + 1); shifts.clear(); })),
                ]),
                const Row(children: [
                  Expanded(child: Center(child: Text('Pzt'))), Expanded(child: Center(child: Text('Sal'))),
                  Expanded(child: Center(child: Text('Çar'))), Expanded(child: Center(child: Text('Per'))),
                  Expanded(child: Center(child: Text('Cum'))), Expanded(child: Center(child: Text('Cmt'))),
                  Expanded(child: Center(child: Text('Paz'))),
                ]),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: (firstWeekday - 1) + daysInMonth,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 6, crossAxisSpacing: 6),
                  itemBuilder: (context, i) {
                    if (i < firstWeekday - 1) return const SizedBox();
                    final day = i - (firstWeekday - 2);
                    final t = shifts[day];
                    return GestureDetector(
                      onTap: () => tapDay(day),
                      child: Container(
                        decoration: BoxDecoration(color: colorOf(t), borderRadius: BorderRadius.circular(10)),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text('$day', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          Text(labelOf(t), style: const TextStyle(fontSize: 8)),
                        ]),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                const Wrap(spacing: 12, children: [
                  Text('🟩 İzin'), Text('🟨 Gündüz 08-17'), Text('🟥 Gece 16-08'), Text('🟪 Tam 08-08'),
                ]),
                const Text('Güne basarak da değiştirebilirsin', style: TextStyle(color: Colors.grey, fontSize: 12)),
              ]),
            ),
            if (message.isNotEmpty) Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(message, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 2.2,
              children: [
                infoCard('Toplam Çalışma', '$totalHours saat'),
                infoCard('Gündüz', '${count('gunduz')} gün'),
                infoCard('Gece', '${count('gece')} nöbet'),
                infoCard('Tam Gün 08-08', '${count('tam')} nöbet'),
                infoCard('İzin / N.İ', '${count('izin')} gün'),
                infoCard('Toplam Nöbet', '${count('gece') + count('tam')}'),
              ],
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: pickAndRead,
              icon: const Icon(Icons.photo_library),
              label: const Text('Fotoğraftan Ekle'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white, padding: const EdgeInsets.all(16)),
            ),
          ],
        ),
      ),
    );
  }

  Widget infoCard(String title, String value) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ]),
    );
  }
}
