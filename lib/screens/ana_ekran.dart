
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../services/ses_servisi.dart';
import 'konum_ekrani.dart';
import 'kamera_ekrani.dart';
import 'sesli_asistan_ekrani.dart';
import 'sesli_notlar_ekrani.dart';

class AnaEkran extends StatefulWidget {
  const AnaEkran({super.key});

  @override
  State<AnaEkran> createState() => _AnaEkranState();
}

class _AnaEkranState extends State<AnaEkran> {
  static const Color bordo = Color(0xFF481E2B);
  static const Color bakir = Color(0xFFA65D43);
  static const Color acikBakir = Color(0xFFD9AD86);
  static const Color bej = Color(0xFFF4E9DC);

  final SesServisi _sesServisi = SesServisi();
  final FlutterTts _tts = FlutterTts();

  bool dinleniyor = false;
  bool komutIsleniyor = false;

  String durumMesaji =
      'Sesli komut vermek için mikrofon düğmesine dokun.';

  @override
  void initState() {
    super.initState();
    ttsHazirla();
  }

  Future<void> ttsHazirla() async {
    await _tts.setLanguage('tr-TR');
    await _tts.setSpeechRate(0.45);
    await _tts.setVolume(1.0);
  }

  Future<void> sesliYanit(String mesaj) async {
    await _tts.stop();
    await _tts.speak(mesaj);
  }

  // MIKROFONU BASLAT
  Future<void> mikrofonuBaslat() async {
    if (komutIsleniyor) return;

    if (dinleniyor) {
      await _sesServisi.dinlemeyiDurdur();

      if (!mounted) return;

      setState(() {
        dinleniyor = false;
        durumMesaji = 'Dinleme durduruldu.';
      });

      await sesliYanit('Dinleme durduruldu.');
      return;
    }

    setState(() {
      durumMesaji = 'Mikrofon hazırlanıyor...';
    });

    final hazir = await _sesServisi.baslat();

    if (!mounted) return;

    if (!hazir) {
      setState(() {
        durumMesaji = 'Ses tanıma başlatılamadı.';
      });

      await sesliYanit('Ses tanıma başlatılamadı.');
      return;
    }

    await sesliYanit(
      'Dinliyorum. Komutunu söyleyebilirsin.',
    );

    if (!mounted) return;

    setState(() {
      dinleniyor = true;
      durumMesaji = 'Dinliyorum...';
    });

    await _sesServisi.dinlemeyiBaslat(
      sonuc: (metin) {
        komutuIsle(metin);
      },
    );
  }

  // TURKCE KARAKTERLERI DUZENLE
  String komutuDuzenle(String metin) {
    return metin
        .toLowerCase()
        .replaceAll('ı', 'i')
        .replaceAll('ş', 's')
        .replaceAll('ğ', 'g')
        .replaceAll('ü', 'u')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c');
  }

  // SESLI KOMUTU ISLE
  Future<void> komutuIsle(String metin) async {
    if (!mounted || komutIsleniyor) return;

    komutIsleniyor = true;

    await _sesServisi.dinlemeyiDurdur();

    if (!mounted) {
      komutIsleniyor = false;
      return;
    }

    setState(() {
      dinleniyor = false;
      durumMesaji = 'Algılanan komut: $metin';
    });

    final komut = komutuDuzenle(metin);

    if (komut.contains('etrafimi tani') ||
        komut.contains('cevremi tani')) {
      await ekraniAc(
        'Çevreni tanıma ekranı açılıyor.',
        const KameraEkrani(),
      );
    } else if (komut.contains('yaziyi oku') ||
        komut.contains('yazi oku')) {
      await ekraniAc(
        'Yazı okuma modu açılıyor.',
        const KameraEkrani(
          baslangicYaziOkumaModu: true,
        ),
      );
    } else if (komut.contains('sesli not')) {
      await ekraniAc(
        'Sesli notlar ekranı açılıyor.',
        const SesliNotlarEkrani(),
      );
    } else if (komut.contains('eczane')) {
      await ekraniAc(
        'Yakınındaki eczaneler aranıyor.',
        const KonumEkrani(
          baslangicAramaTuru: 'eczane',
        ),
      );
    } else if (komut.contains('hastane')) {
      await ekraniAc(
        'Yakınındaki hastaneler aranıyor.',
        const KonumEkrani(
          baslangicAramaTuru: 'hastane',
        ),
      );
    } else if (komut.contains('market')) {
      await ekraniAc(
        'Yakınındaki marketler aranıyor.',
        const KonumEkrani(
          baslangicAramaTuru: 'market',
        ),
      );
    } else if (komut.contains('atm')) {
      await ekraniAc(
        'Yakınındaki ATM noktaları aranıyor.',
        const KonumEkrani(
          baslangicAramaTuru: 'ATM',
        ),
      );
    } else if (komut.contains('restoran')) {
      await ekraniAc(
        'Yakınındaki restoranlar aranıyor.',
        const KonumEkrani(
          baslangicAramaTuru: 'restoran',
        ),
      );
    } else if (komut.contains('konumumu bul') ||
        komut.contains('konumumu goster')) {
      await ekraniAc(
        'Konum ekranı açılıyor.',
        const KonumEkrani(),
      );
    } else if (komut.contains('sesli asistani ac') ||
        komut.contains('sesli asistan')) {
      await ekraniAc(
        'Sesli asistan ekranı açılıyor.',
        const SesliAsistanEkrani(),
      );
    } else {
      await sesliYanit(
        'Bu komutu anlayamadım. Lütfen tekrar söyle.',
      );

      if (mounted) {
        setState(() {
          durumMesaji =
              'Komut anlaşılamadı. Tekrar deneyebilirsin.';
        });
      }
    }

    komutIsleniyor = false;
  }

  // ISTENEN EKRANI AC
  Future<void> ekraniAc(
    String mesaj,
    Widget ekran,
  ) async {
    await sesliYanit(mesaj);

    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ekran,
      ),
    );

    if (!mounted) return;

    setState(() {
      durumMesaji =
          'Sesli komut vermek için mikrofon düğmesine dokun.';
    });
  }

  @override
  void dispose() {
    _sesServisi.kapat();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bej,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            const SizedBox(height: 15),

            // LOGO
            Center(
              child: Column(
                children: [
                  Semantics(
                    image: true,
                    label: 'NAVORA uygulama logosu',
                    child: Container(
                      width: 110,
                      height: 110,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: bordo,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Image.asset(
                        'assets/navora_logo.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'NAVORA',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 4,
                      color: bordo,
                    ),
                  ),

                  const SizedBox(height: 5),

                  const Text(
                    'Her adımda yanında.',
                    style: TextStyle(
                      fontSize: 15,
                      color: bakir,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 35),

            const Text(
              'Merhaba!',
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.bold,
                color: bordo,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Bugün sana nasıl yardımcı olabilirim?',
              style: TextStyle(
                fontSize: 16,
                color: Colors.black87,
              ),
            ),

            const SizedBox(height: 22),

            // SESLI KOMUT BUTONU
            Semantics(
              button: true,
              label: dinleniyor
                  ? 'Dinlemeyi durdur'
                  : 'Sesli komut vermek için dokun',
              child: SizedBox(
                height: 65,
                child: ElevatedButton.icon(
                  onPressed: mikrofonuBaslat,
                  icon: Icon(
                    dinleniyor
                        ? Icons.mic
                        : Icons.mic_none_rounded,
                    size: 30,
                  ),
                  label: Text(
                    dinleniyor
                        ? 'Dinlemeyi Durdur'
                        : 'Sesli Komut Ver',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: bordo,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            Semantics(
              liveRegion: true,
              child: Center(
                child: Text(
                  durumMesaji,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: bordo,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 25),

            // CEVREMI TANI
            FeatureCard(
              icon: Icons.camera_alt_rounded,
              title: 'Çevremi Tanı',
              description:
                  'Çevrendeki nesneleri, ortamı tanı ve yazıları oku.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const KameraEkrani(),
                  ),
                );
              },
            ),

            // SESLI ASISTAN
            FeatureCard(
              icon: Icons.mic_rounded,
              title: 'Sesli Asistan',
              description:
                  'Konuşarak NAVORA ile iletişim kur.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        const SesliAsistanEkrani(),
                  ),
                );
              },
            ),

            // KONUM VE YON
            FeatureCard(
              icon: Icons.location_on_rounded,
              title: 'Konum ve Yön',
              description:
                  'Yakındaki yerleri bul ve rota oluştur.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const KonumEkrani(),
                  ),
                );
              },
            ),

            // SESLI NOTLAR
            FeatureCard(
              icon: Icons.note_alt_rounded,
              title: 'Sesli Notlar',
              description:
                  'Konuşarak not oluştur, kaydet ve daha sonra dinle.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        const SesliNotlarEkrani(),
                  ),
                );
              },
            ),

            const SizedBox(height: 20),

            const Center(
              child: Text(
                'NAVORA • Bağımsız yaşama destek',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: bakir,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// OZELLIK KARTLARI
class FeatureCard extends StatelessWidget {
  static const Color bordo = Color(0xFF481E2B);
  static const Color bakir = Color(0xFFA65D43);
  static const Color acikBakir = Color(0xFFD9AD86);

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  const FeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Semantics(
        button: true,
        label: '$title. $description',
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 55,
                  height: 55,
                  decoration: BoxDecoration(
                    color: bordo,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(
                    icon,
                    color: acikBakir,
                    size: 30,
                  ),
                ),

                const SizedBox(width: 16),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: bordo,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        description,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),

                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: bakir,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
