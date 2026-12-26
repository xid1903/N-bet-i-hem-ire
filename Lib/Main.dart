import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

void main() => runApp(const MaterialApp(home: AnaSayfa()));

class Nobet {
  final String isim;
  final int gun;
  final int saat;
  Nobet(this.isim, this.gun, this.saat);
}

class AnaSayfa extends StatefulWidget {
  const AnaSayfa({super.key});
  @override
  State<AnaSayfa> createState() => _AnaSayfaState();
}

class _AnaSayfaState extends State<AnaSayfa> {
  String tip = 'Kadrolu';
  List<Nobet> liste = [];

  List<Nobet> cizelgeyiCoz(String metin) {
    List<Nobet> sonuc = [];
    for (var satir in metin.split('\n')) {
      var p = satir.trim().split(RegExp(r'\s+'));
      if (p.length >= 3) {
        sonuc.add(Nobet(p[0], int.tryParse(p[1]) ?? 1, int.tryParse(p[2]) ?? 8));
      }
    }
    return sonuc;
  }

  void onayEkrani(String metin) {
    final c = TextEditingController(text: metin);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Çizelgeyi Onayla'),
        content: TextField(controller: c, maxLines: 10),
        actions: [
          TextButton(
            onPressed: () {
              setState(() => liste = cizelgeyiCoz(c.text));
              Navigator.pop(context);
            },
            child: const Text('Onayla'),
          ),
        ],
      ),
    );
  }

  Future<void> fotografEkle() async {
    final secim = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (secim == null) return;
    final taniyici = TextRecognizer(script: TextRecognitionScript.latin);
    final sonuc = await taniyici.processImage(InputImage.fromFilePath(secim.path));
    await taniyici.close();
    onayEkrani(sonuc.text.isEmpty ? 'Yazı okunamadı' : sonuc.text);
  }

  @override
  Widget build(BuildContext context) {
    int toplam = liste.fold(0, (a, b) => a + b.saat);
    return Scaffold(
      appBar: AppBar(title: const Text('Nöbetçi Hemşire')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                ChoiceChip(
                  label: const Text('Kadrolu'),
                  selected: tip == 'Kadrolu',
                  onSelected: (_) => setState(() => tip = 'Kadrolu'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Sözleşmeli'),
                  selected: tip == 'Sözleşmeli',
                  onSelected: (_) => setState(() => tip = 'Sözleşmeli'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: fotografEkle,
              child: const Text('Fotoğraftan Ekle'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => onayEkrani(''),
              child: const Text('Elle Ekle'),
            ),
            const SizedBox(height: 16),
            Text('Toplam mesai: $toplam saat'),
            Expanded(
              child: ListView.builder(
                itemCount: liste.length,
                itemBuilder: (_, i) => ListTile(
                  title: Text(liste[i].isim),
                  subtitle: Text('${liste[i].gun}. gün - ${liste[i].saat} saat'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
