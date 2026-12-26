import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

void main() => runApp(const NobetciHemsireApp());

class NobetciHemsireApp extends StatelessWidget {
  const NobetciHemsireApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Nöbetçi Hemşire',
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        home: const AnaSayfa(),
      );
}

class Nobet {
  final DateTime tarih;
  final int saat;
  final bool riskli, gece, bayram;
  Nobet(this.tarih, this.saat, this.riskli, this.gece, this.bayram);
}

class AnaSayfa extends StatefulWidget {
  const AnaSayfa({super.key});
  @override
  State<AnaSayfa> createState() => _AnaSayfaState();
}

class _AnaSayfaState extends State<AnaSayfa> {
  DateTime ay = DateTime(DateTime.now().year, DateTime.now().month);
  final List<Nobet> nobetler = [];
  final adController = TextEditingController();
  bool kadrolu = true, lisans = true, okunuyor = false;

  double get saatUcreti {
    if (kadrolu && lisans) return 156.37;
    if (kadrolu) return 132.90;
    if (lisans) return 134.29;
    return 114.15;
  }

  double ucret(Nobet n) {
    double u = saatUcreti * n.saat;
    if (n.riskli) u *= 1.5;
    if (n.gece) u *= 1.1;
    if (n.bayram) u *= 1.25;
    return u;
  }

  List<Nobet> get buAy => nobetler
      .where((n) => n.tarih.year == ay.year && n.tarih.month == ay.month)
      .toList();
  int get toplamSaat => buAy.fold(0, (t, n) => t + n.saat);
  double get toplamPara => buAy.fold(0, (t, n) => t + ucret(n));

  Future<void> fotograftanEkle(ImageSource kaynak) async {
    final foto = await ImagePicker().pickImage(source: kaynak);
    if (foto == null) return;
    setState(() => okunuyor = true);
    final taniyici = TextRecognizer(script: TextRecognitionScript.latin);
    final sonuc = await taniyici.processImage(InputImage.fromFilePath(foto.path));
    await taniyici.close();
    setState(() => okunuyor = false);
    final bulunan = cizelgeyiCoz(sonuc.text);
    if (!mounted) return;
    if (bulunan.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Nöbet bulunamadı. Adını ve çizelgeyi kontrol et.')));
      return;
    }
    onayEkrani(bulunan);
  }

  List<Nobet> cizelgeyiCoz(String met
