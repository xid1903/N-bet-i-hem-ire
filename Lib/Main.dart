
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: AnaSayfa()));

class AnaSayfa extends StatelessWidget {
  const AnaSayfa({super.key});

  // Gün: kod  (fotoğraftan okunan buraya gelecek)
  static const cizelge = <int, String>{
    1: '08-17', 2: '16-08', 3: 'N.İ', 4: '08-17', 5: '08-08',
    6: 'N.İ', 7: 'Y.İ', 8: 'Y.İ', 9: '16-08', 10: '08-17',
    11: 'R', 12: '08-17', 13: '16-08', 14: 'N.İ', 15: '08-17',
    16: '08-17', 17: '16-08', 18: 'E.İ', 19: '08-17', 20: '08-08',
    21: 'N.İ', 22: '08-17', 23: '16-08', 24: '08-17', 25: 'Y.İ',
    26: '08-17', 27: '16-08', 28: 'N.İ', 29: '08-17', 30: '08-17', 31: '16-08',
  };

  bool izinMi(String k) => ['N.İ', 'Y.İ', 'R', 'E.İ'].contains(k);

  Widget gunKutusu(int gun) {
    final kod = cizelge[gun] ?? '';
    Color renk;
    if (izinMi(kod)) {
      renk = Colors.green.shade400;
    } else if (kod.startsWith('16-08')) {
      renk = Colors.red.shade400;
    } else if (kod.startsWith('08-
