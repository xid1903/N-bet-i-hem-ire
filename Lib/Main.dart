import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

void main() => runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: AnaSayfa()));

class AnaSayfa extends StatefulWidget {
  const AnaSayfa({super.key});
  @override State<AnaSayfa> createState() => _AnaSayfaState();
}

class _AnaSayfaState extends State<AnaSayfa> {
  final adKontrol = TextEditingController();
  String durum = 'Önce adını yaz, sonra fotoğraftan ekle';
  DateTime ay = DateTime(2026, 12);
  Map<int, String> cizelge = {
    1: '08-17', 2: '16-08', 3: 'N.İ', 4: '08-17', 5: '08-08',
    6: 'N.İ', 7: 'Y.İ', 8: 'Y.İ', 9: '16-08', 10: '08-17',
    11: 'R', 12: '08-17', 13: '16-08', 14: 'N.İ', 15: '08-17',
    16: '08-17', 17: '16-08', 18: 'E.İ', 19: '08-17', 20: '08-08',
    21: 'N.İ', 22: '08-17', 23: '16-08', 24: '08-17', 25: 'Y.İ',
    26: '08-17', 27: '16-08', 28: 'N.İ', 29: '08-17', 30: '08-17', 31: '16-08',
  };

  static const aylar = ['Ocak','Şubat','Mart','Nisan','Mayıs','Haziran','Temmuz','Ağustos','Eylül','Ekim','Kasım','Aralık'];
  static const sozler = [
    'Bugün birinin hayatında sessiz bir kahramansın.','Gülüşün, en iyi ilaçtan daha hızlı etki eder.',
    'Yorgun olsan da kalbin hâlâ ışık saçıyor.','Bir hastanın duası, bütün nöbeti güzelleştirir.',
    'Sen varsın diye bu gece biraz daha güvenli.','Küçük bir iyiliğin, bir ömür hatırlanır.',
    'Kalbinle çalışıyorsun, o yüzden bu kadar güzelsin.','Bugün de birinin umudu olacaksın.',
    'Nöbet biter, bıraktığın iz kalır.','Ellerin şifa, sözlerin teselli.',
    'Zor bir gece olabilir ama sen daha güçlüsün.','Bir tebessümün, koridoru aydınlatır.',
    'Sevgiyle bakan gözler, en iyi tedavidir.','Bugün kendine de şefkat göstermeyi unutma.',
    'Senin varlığın, birilerine nefes oluyor.','Her nöbet, gizli bir iyilik hikâyesidir.',
    'Kalbinin sıcaklığı, üniformandan taşıyor.','Bir gün değil, her gün değerlisin.',
    'Yorgunluğun geçecek, güzelliğin kalacak.','Bugün bir kalbe dokunacaksın, farkında olmadan.',
    'İyi ki varsın, iyi ki bu mesleği seçmişsin.','Gece uzun olabilir ama ışığın yeter.',
    'Şefkatin, en sessiz süper gücün.','Bir hastanın gülümsemesi, senin eserin.',
    'Kendine inan, biz sana zaten inanıyoruz.','Bugün de kalbinle fark yaratacaksın.',
    'Sevgi, senin elinde tedaviye dönüşüyor.','Nöbet arkadaşın değil, gönül arkadaşısın.',
    'Her sabah, seninle biraz daha umutlu.','Güzelliğin yorgunluğundan değil, kalbinden.',
    'Bu ay da bir sürü kalbe iyi geldin.',
  ];

  String get gununSozu {
    final simdi = DateTime.now();
    return sozler[simdi.difference(DateTime(simdi.year)).inDays % sozler.length];
  }

  static const saatlik = 90 * 1.575512;
  bool izinMi(String k) => ['N.İ', 'Y.İ', 'R', 'E.İ'].contains(k);

  String sadelestir(String s) => s.toUpperCase()
      .replaceAll('İ', 'I').replaceAll('Ş', 'S').replaceAll('Ğ', 'G')
      .replaceAll('Ü', 'U').replaceAll('Ö', 'O').replaceAll('Ç', 'C')
      .replaceAll('.', '').replaceAll(' ', '');

  String kodDuzelt(String s) {
    final k = sadelestir(s);
    if (k.contains('08-17') || k.contains('0817')) return '08-17';
    if (k.contains('16-08') || k.contains('1608')) return '16-08';
    if (k.contains('08-08') || k.contains('0808')) return '08-08';
    if (k == 'NI') return 'N.İ';
    if (k == 'YI') return 'Y.İ';
    if (k == 'EI') return 'E.İ';
    if (k == 'R') return 'R';
    return '';
  }

  Future<void> fotografEkle() async {
    final ad = sadelestir(adKontrol.text);
    if (ad.isEmpty) { setState(() => durum = 'Önce adını yaz'); return; }
    final secim = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (secim == null) return;
    setState(() => durum = 'Fotoğraf okunuyor...');
    final taniyici = TextRecognizer(script: TextRecognitionScript.latin);
    final sonuc = await taniyici.processImage(InputImage.fromFilePath(secim.path));
    await taniyici.close();
    final kelimeler = <TextElement>[];
    for (final blok in sonuc.blocks) {
      for (final satir in blok.lines) { kelimeler.addAll(satir.elements); }
    }
    TextElement? isimKelimesi;
    for (final k in kelimeler) {
      if (sadelestir(k.text).length > 2 &&
          (sadelestir(k.text).contains(ad) || ad.contains(sadelestir(k.text)))) {
        isimKelimesi = k; break;
      }
    }
    if (isimKelimesi == null) {
      setState(() => durum = 'Adın fotoğrafta bulunamadı, daha yakından ve düz çek');
      return;
    }
    final satirY = isimKelimesi.boundingBox.center.dy;
    final satirdakiler = kelimeler.where((k) =>
        (k.boundingBox.center.dy - satirY).abs() < 25 &&
        k.boundingBox.left > isimKelimesi!.boundingBox.right).toList()
      ..sort((a, b) => a.boundingBox.left.compareTo(b.boundingBox.left));
    final kodlar = <String>[];
    for (final k in satirdakiler) {
      final kod = kodDuzelt(k.text);
      if (kod.isNotEmpty) kodlar.add(kod);
    }
    if (kodlar.isEmpty) {
      setState(() => durum = 'Satırın bulundu ama kodlar okunamadı');
      return;
    }
    setState(() {
      cizelge = {for (int i = 0; i < kodlar.length && i < 31; i++) i + 1: kodlar[i]};
      durum = '${kodlar.length} gün okundu, yanlış varsa güne basıp düzelt';
    });
  }

  void gunDuzenle(int gun) {
    final secenekler = ['08-17', '16-08', '08-08', 'N.İ', 'Y.İ', 'R', 'E.İ', ''];
    showDialog(context: context, builder: (_) => AlertDialog(
      title: Text('$gun ${aylar[ay.month - 1]}'),
      content: Wrap(spacing: 8, children: [
        for (final s in secenekler)
          ChoiceChip(label: Text(s.isEmpty ? 'Boş' : s), selected: cizelge[gun] == s,
            onSelected: (_) { setState(() => cizelge[gun] = s); Navigator.pop(context); }),
      ]),
    ));
  }

  List<int> saatler(String kod) {
    if (kod.startsWith('08-17')) return [8, 0];
    if (kod.startsWith('16-08')) return [4, 12];
    if (kod.startsWith('08-08')) return [12, 12];
    return [0, 0];
  }

  Map<String, double> hesapla() {
    double toplam = 0, mesai = 0, gunduz = 0, gece = 0;
    for (int hafta = 0; hafta < 5; hafta++) {
      double haftaSaat = 0;
      for (int g = hafta * 7 + 1; g <= hafta * 7 + 7 && g <= 31; g++) {
        final s = saatler(cizelge[g] ?? '');
        for (int i = 0; i < 2; i++) {
          for (int h = 0; h < s[i]; h++) {
            toplam++; haftaSaat++;
            if (haftaSaat > 40) { mesai++; if (i == 0) { gunduz++; } else { gece++; } }
          }
        }
      }
    }
    return {'toplam': toplam, 'mesai': mesai, 'gunduz': gunduz, 'gece': gece,
      'ucret': (gunduz + gece * 1.1) * saatlik * 1.5,
      'acilFarki': (gunduz + gece * 1.1) * saatlik * 0.5};
  }

  Widget gunKutusu(int gun) {
    final kod = cizelge[gun] ?? '';
    final icerik = Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text('$gun', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      Text(kod, style: const TextStyle(fontSize: 9)),
    ]);
    BoxDecoration sus;
    if (kod.startsWith('08-08')) {
      sus = BoxDecoration(borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Colors.amber.shade400, Colors.amber.shade400, Colors.red.shade400, Colors.red.shade400],
          stops: const [0, 0.5, 0.5, 1]));
    } else {
      final renk = izinMi(kod) ? Colors.green.shade400
          : kod.startsWith('16-08') ? Colors.red.shade400
          : kod.startsWith('08-17') ? Colors.amber.shade400 : Colors.grey.shade200;
      sus = BoxDecoration(color: renk, borderRadius: BorderRadius.circular(12));
    }
    return GestureDetector(onTap: () => gunDuzenle(gun),
      child: Container(margin: const EdgeInsets.all(3), decoration: sus, child: icerik));
  }

  Widget aciklama(Color renk, String yazi) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 14, height: 14, decoration: BoxDecoration(color: renk, borderRadius: BorderRadius.circular(4))),
    const SizedBox(width: 5), Text(yazi, style: const TextStyle(fontSize: 12)),
  ]);

  Widget bilgi(String baslik, String deger, String alt, IconData ikon) => Card(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: Padding(padding: const EdgeInsets.all(14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(ikon, color: const Color(0xFF0E7C7B), size: 20),
        const SizedBox(height: 6),
        Text(baslik, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        Text(deger, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        Text(alt, style: const TextStyle(color: Colors.grey, fontSize: 11)),
      ])));

  @override
  Widget build(BuildContext context) {
    final h = hesapla();
    String saat(double v) => '${v.toStringAsFixed(0)} saat';
    String tl(double v) => '₺${v.toStringAsFixed(0)}';
    final gunSayisi = DateTime(ay.year, ay.month + 1, 0).day;
    final ilkGunBosluk = DateTime(ay.year, ay.month, 1).weekday - 1;
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F7),
      body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: const Color(0xFF0E7C7B), borderRadius: BorderRadius.circular(24)),
          child: Row(children: [
            const CircleAvatar(radius: 28, backgroundColor: Colors.white24,
              child: Icon(Icons.medical_services, color: Colors.white, size: 30)),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Nöbetçi Hemşire', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              Text('${aylar[ay.month - 1]} ${ay.year} - Acil Servis', style: const TextStyle(color: Colors.white70, fontSize: 15)),
            ])),
            const Icon(Icons.notifications_none, color: Colors.white),
          ]),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity, padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.pink.shade50, borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            const Icon(Icons.favorite, color: Colors.pink),
            const SizedBox(width: 10),
            Expanded(child: Text(gununSozu, style: const TextStyle(fontSize: 16, fontStyle: FontStyle.italic))),
          ]),
        ),
        const SizedBox(height: 16),
        TextField(controller: adKontrol,
          decoration: const InputDecoration(labelText: 'Adın Soyadın', border: OutlineInputBorder())),
        const SizedBox(height: 8),
        Text(durum, style: const TextStyle(color: Colors.grey)),
        const SizedBox(height: 12),
        Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              IconButton(icon: const Icon(Icons.chevron_left),
                onPressed: () => setState(() => ay = DateTime(ay.year, ay.month - 1))),
              Text('${aylar[ay.month - 1]} ${ay.year}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              IconButton(icon: const Icon(Icons.chevron_right),
                onPressed: () => setState(() => ay = DateTime(ay.year, ay.month + 1))),
            ]),
            Row(children: [
              for (final g in ['Pzt','Sal','Çar','Per','Cum','Cmt','Paz'])
                Expanded(child: Center(child: Text(g, style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 12)))),
            ]),
            const SizedBox(height: 8),
            GridView.count(crossAxisCount: 7, shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (int i = 0; i < ilkGunBosluk; i++) const SizedBox(),
                for (int g = 1; g <= gunSayisi; g++) gunKutusu(g),
              ]),
            const SizedBox(height: 12),
            Wrap(spacing: 14, runSpacing: 6, children: [
              aciklama(Colors.green.shade400, 'İzin'),
              aciklama(Colors.amber.shade400, 'Gündüz 08-17'),
              aciklama(Colors.red.shade400, 'Gece 16-08'),
            ]),
          ]))),
        const SizedBox(height: 12),
        GridView.count(crossAxisCount: 2, shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(), childAspectRatio: 1.55,
          children: [
            bilgi('Toplam Çalışma', saat(h['toplam']!), 'Bu ayki toplam', Icons.work),
            bilgi('Mesai (40 saat üstü)', saat(h['mesai']!), 'Haftalık sınır üstü', Icons.schedule),
            bilgi('Gündüz Mesai', saat(h['gunduz']!), 'Normal ücret', Icons.wb_sunny),
            bilgi('Gece Mesai', saat(h['gece']!), '%10 gece farkı ile', Icons.nightlight),
            bilgi('Acil Farkı (%50)', tl(h['acilFarki']!), 'Acil servis farkı', Icons.local_hospital),
            bilgi('Toplam Nöbet Ücreti', tl(h['ucret']!), 'Tahmini tutar', Icons.payments),
          ]),
        const SizedBox(height: 12),
        ElevatedButton.icon(onPressed: fotografEkle, icon: const Icon(Icons.photo),
          label: const Text('Fotoğraftan Ekle'),
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0E7C7B),
            foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14))),
      ])),
    );
  }
}
