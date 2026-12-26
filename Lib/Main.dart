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
  Map<int, String> cizelge = {
    1: '08-17', 2: '16-08', 3: 'N.İ', 4: '08-17', 5: '08-08',
    6: 'N.İ', 7: 'Y.İ', 8: 'Y.İ', 9: '16-08', 10: '08-17',
    11: 'R', 12: '08-17', 13: '16-08', 14: 'N.İ', 15: '08-17',
    16: '08-17', 17: '16-08', 18: 'E.İ', 19: '08-17', 20: '08-08',
    21: 'N.İ', 22: '08-17', 23: '16-08', 24: '08-17', 25: 'Y.İ',
    26: '08-17', 27: '16-08', 28: 'N.İ', 29: '08-17', 30: '08-17', 31: '16-08',
  };

  static const saatlik = 90 * 1.575512;
  bool izinMi(String k) => ['N.İ', 'Y.İ', 'R', 'E.İ'].contains(k);

  String sadelestir(String s) => s.toUpperCase()
      .replaceAll('İ', 'I').replaceAll('I', 'I').replaceAll('Ş', 'S')
      .replaceAll('Ğ', 'G').replaceAll('Ü', 'U').replaceAll('Ö', 'O')
      .replaceAll('Ç', 'C').replaceAll('.', '').replaceAll(' ', '');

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
    if (ad.isEmpty) {
      setState(() => durum = 'Önce adını yaz');
      return;
    }
    final secim = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (secim == null) return;
    setState(() => durum = 'Fotoğraf okunuyor...');
    final taniyici = TextRecognizer(script: TextRecognitionScript.latin);
    final sonuc = await taniyici.processImage(InputImage.fromFilePath(secim.path));
    await taniyici.close();

    // Bütün kelimeleri konumlarıyla topla
    final kelimeler = <TextElement>[];
    for (final blok in sonuc.blocks) {
      for (final satir in blok.lines) {
        kelimeler.addAll(satir.elements);
      }
    }
    // İsmin geçtiği kelimeyi bul
    TextElement? isimKelimesi;
    for (final k in kelimeler) {
      if (sadelestir(k.text).contains(ad) || ad.contains(sadelestir(k.text))) {
        if (sadelestir(k.text).length > 2) { isimKelimesi = k; break; }
      }
    }
    if (isimKelimesi == null) {
      setState(() => durum = 'Adın fotoğrafta bulunamadı, daha yakından ve düz çek');
      return;
    }
    // Aynı satırdaki kodları soldan sağa sırala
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
      title: Text('$gun Aralık'),
      content: Wrap(spacing: 8, children: [
        for (final s in secenekler)
          ChoiceChip(label: Text(s.isEmpty ? 'Boş' : s),
            selected: cizelge[gun] == s,
            onSelected: (_) {
              setState(() => cizelge[gun] = s);
              Navigator.pop(context);
            }),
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
            if (haftaSaat > 40) {
              mesai++;
              if (i == 0) { gunduz++; } else { gece++; }
            }
          }
        }
      }
    }
    final ucret = (gunduz + gece * 1.1) * saatlik * 1.5;
    final acilFarki = (gunduz + gece * 1.1) * saatlik * 0.5;
    return {'toplam': toplam, 'mesai': mesai, 'gunduz': gunduz,
            'gece': gece, 'ucret': ucret, 'acilFarki': acilFarki};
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
        gradient: LinearGradient(colors: [Colors.amber.shade400, Colors.amber.shade400, Colors.red.shade400, Colors.red.shade400], stops: const [0, 0.5, 0.5, 1]));
    } else {
      final renk = izinMi(kod) ? Colors.green.shade400
          : kod.startsWith('16-08') ? Colors.red.shade400
          : kod.startsWith('08-17') ? Colors.amber.shade400
          : Colors.grey.shade200;
      sus = BoxDecoration(color: renk, borderRadius: BorderRadius.circular(12));
    }
    return GestureDetector(onTap: () => gunDuzenle(gun),
      child: Container(margin: const EdgeInsets.all(3), decoration: sus, child: icerik));
  }

  Widget bilgi(String baslik, String deger, IconData ikon) => Card(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: Padding(padding: const EdgeInsets.all(14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(ikon, color: const Color(0xFF0E7C7B), size: 20),
        const SizedBox(height: 6),
        Text(baslik, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        Text(deger, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ])));

  @override
  Widget build(BuildContext context) {
    final h = hesapla();
    String saat(double v) => '${v.toStringAsFixed(0)} saat';
    String tl(double v) => '₺${v.toStringAsFixed(0)}';
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F7),
      body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: const Color(0xFF0E7C7B), borderRadius: BorderRadius.circular(24)),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Nöbetçi Hemşire', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
            SizedBox(height: 4),
            Text('Aralık 2026 - Acil Servis', style: TextStyle(color: Colors.white70, fontSize: 16)),
          ]),
        ),
        const SizedBox(height: 16),
        TextField(controller: adKontrol,
          decoration: const InputDecoration(labelText: 'Adın Soyadın', border: OutlineInputBorder())),
        const SizedBox(height: 8),
        Text(durum, style: const TextStyle(color: Colors.grey)),
        const SizedBox(height: 12),
        Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(padding: const EdgeInsets.all(12),
            child: GridView.count(crossAxisCount: 7, shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: List.generate(31, (i) => gunKutusu(i + 1))))),
        const SizedBox(height: 12),
        GridView.count(crossAxisCount: 2, shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(), childAspectRatio: 1.9,
          children: [
            bilgi('Toplam Çalışma', saat(h['toplam']!), Icons.work),
            bilgi('Mesai (40 saat üstü)', saat(h['mesai']!), Icons.schedule),
            bilgi('Gündüz Mesai', saat(h['gunduz']!), Icons.wb_sunny),
            bilgi('Gece Mesai', saat(h['gece']!), Icons.nightlight),
            bilgi('Acil Farkı (%50)', tl(h['acilFarki']!), Icons.local_hospital),
            bilgi('Toplam Nöbet Ücreti', tl(h['ucret']!), Icons.payments),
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
  
