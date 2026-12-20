
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:image_picker/image_picker.dart';

import '../services/yapay_zeka_servisi.dart';
import '../services/metin_tanima_servisi.dart';

class KameraEkrani extends StatefulWidget {
  final bool baslangicYaziOkumaModu;

  const KameraEkrani({
    super.key,
    this.baslangicYaziOkumaModu = false,
  });

  @override
  State<KameraEkrani> createState() => _KameraEkraniState();
}

class _KameraEkraniState extends State<KameraEkrani> {
  CameraController? kameraKontrolcusu;

  final YapayZekaServisi yapayZeka = YapayZekaServisi();
  final MetinTanimaServisi metinServisi = MetinTanimaServisi();
  final FlutterTts sesMotoru = FlutterTts();
  final ImagePicker resimSecici = ImagePicker();

  bool yukleniyor = true;
  bool analizEdiliyor = false;
  bool seslendiriliyor = false;
  late bool yaziOkumaModu;

  String hataMesaji = '';
  String sonucMetni = '';

  @override
  void initState() {
    super.initState();

    yaziOkumaModu = widget.baslangicYaziOkumaModu;

    sesMotorunuHazirla();
    kamerayiBaslat();
  }

  Future<void> sesMotorunuHazirla() async {
    try {
      await sesMotoru.setLanguage('tr-TR');
      await sesMotoru.setSpeechRate(0.45);
      await sesMotoru.setVolume(1.0);
      await sesMotoru.setPitch(1.0);
      await sesMotoru.awaitSpeakCompletion(true);

      sesMotoru.setStartHandler(() {
        if (!mounted) return;
        setState(() => seslendiriliyor = true);
      });

      sesMotoru.setCompletionHandler(() {
        if (!mounted) return;
        setState(() => seslendiriliyor = false);
      });

      sesMotoru.setErrorHandler((mesaj) {
        if (!mounted) return;
        setState(() {
          seslendiriliyor = false;
          hataMesaji = 'Seslendirme hatası: $mesaj';
        });
      });
    } catch (e) {
      debugPrint('SES MOTORU HATASI: $e');
    }
  }

  Future<void> sesliOku(String metin) async {
    try {
      await sesMotoru.stop();
      await sesMotoru.speak(metin);
    } catch (e) {
      debugPrint('SESLENDİRME HATASI: $e');

      if (!mounted) return;

      setState(() {
        hataMesaji = 'Seslendirilemedi: $e';
      });
    }
  }

  Future<void> kamerayiBaslat() async {
    try {
      debugPrint('KAMERA BAŞLATILIYOR');

      final kameralar = await availableCameras();

      debugPrint('BULUNAN KAMERA SAYISI: ${kameralar.length}');

      if (kameralar.isEmpty) {
        throw Exception('Kullanılabilir kamera bulunamadı.');
      }

      final arkaKamera = kameralar.firstWhere(
        (kamera) =>
            kamera.lensDirection == CameraLensDirection.back,
        orElse: () => kameralar.first,
      );

      kameraKontrolcusu = CameraController(
        arkaKamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await kameraKontrolcusu!.initialize();

      debugPrint('KAMERA HAZIR');

      if (!mounted) return;

      setState(() {
        yukleniyor = false;
        hataMesaji = '';
      });
    } catch (e) {
      debugPrint('KAMERA BAŞLATMA HATASI: $e');

      await kameraKontrolcusu?.dispose();
      kameraKontrolcusu = null;

      if (!mounted) return;

      setState(() {
        hataMesaji = 'Kamera başlatılamadı: $e';
        yukleniyor = false;
      });
    }
  }

  Future<void> fotografiIsle(String fotografYolu) async {
    if (analizEdiliyor) return;

    final bool secilenMod = yaziOkumaModu;

    setState(() {
      analizEdiliyor = true;
      sonucMetni = '';
      hataMesaji = '';
    });

    try {
      debugPrint('FOTOĞRAF ANALİZİ BAŞLADI');
      debugPrint('FOTOĞRAF YOLU: $fotografYolu');

      String sonuc;

      if (secilenMod) {
        debugPrint('OCR İŞLEMİ BAŞLIYOR');

        sonuc = await metinServisi.fotografdakiMetniTani(
          fotografYolu,
        );

        debugPrint('OCR SONUCU: $sonuc');
      } else {
        debugPrint('GEMINI ANALİZİ BAŞLIYOR');

        sonuc = await yapayZeka.fotografiAcikla(
          fotografYolu,
        );

        debugPrint('GEMINI SONUCU: $sonuc');
      }

      if (!mounted) return;

      setState(() {
        sonucMetni = sonuc;
        analizEdiliyor = false;
      });

      await sesliOku(sonuc);
    } catch (e) {
      debugPrint('FOTOĞRAF İŞLEME HATASI: $e');

      if (!mounted) return;

      setState(() {
        analizEdiliyor = false;
        hataMesaji = 'İşlem başarısız: $e';
      });
    }
  }

  Future<void> fotografCek() async {
    debugPrint('FOTOĞRAF ÇEK BUTONUNA BASILDI');

    final kamera = kameraKontrolcusu;

    if (kamera == null) {
      setState(() {
        hataMesaji = 'Kamera henüz hazır değil.';
      });
      return;
    }

    if (!kamera.value.isInitialized) {
      setState(() {
        hataMesaji = 'Kamera başlatılmamış.';
      });
      return;
    }

    if (kamera.value.isTakingPicture || analizEdiliyor) {
      debugPrint('KAMERA MEŞGUL');
      return;
    }

    try {
      setState(() {
        hataMesaji = '';
        sonucMetni = '';
      });

      debugPrint('FOTOĞRAF ÇEKİMİ BAŞLIYOR');

      final XFile fotograf = await kamera.takePicture();

      debugPrint('FOTOĞRAF ÇEKİLDİ: ${fotograf.path}');

      if (!mounted) return;

      await fotografiIsle(fotograf.path);
    } catch (e) {
      debugPrint('FOTOĞRAF ÇEKME HATASI: $e');

      if (!mounted) return;

      setState(() {
        hataMesaji = 'Fotoğraf çekilemedi: $e';
      });
    }
  }

  Future<void> galeridenFotografSec() async {
    if (analizEdiliyor) return;

    try {
      debugPrint('GALERİ AÇILIYOR');

      final XFile? fotograf = await resimSecici.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );

      if (fotograf == null) {
        debugPrint('FOTOĞRAF SEÇİLMEDİ');
        return;
      }

      debugPrint('GALERİ FOTOĞRAFI: ${fotograf.path}');

      if (!mounted) return;

      await fotografiIsle(fotograf.path);
    } catch (e) {
      debugPrint('GALERİ HATASI: $e');

      if (!mounted) return;

      setState(() {
        hataMesaji = 'Fotoğraf seçilemedi: $e';
      });
    }
  }

  void modDegistir(bool yaziModu) {
    if (analizEdiliyor) return;

    sesMotoru.stop();

    setState(() {
      yaziOkumaModu = yaziModu;
      sonucMetni = '';
      hataMesaji = '';
      seslendiriliyor = false;
    });
  }

  @override
  void dispose() {
    sesMotoru.stop();
    metinServisi.kapat();
    kameraKontrolcusu?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF481E2B),
      appBar: AppBar(
        title: Text(
          yaziOkumaModu ? 'Yazıları Oku' : 'Çevremi Tanı',
        ),
        backgroundColor: const Color(0xFF481E2B),
        foregroundColor: Colors.white,
      ),
      body: yukleniyor
          ? const Center(
              child: CircularProgressIndicator(
                color: Color(0xFFD9AD86),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: analizEdiliyor
                              ? null
                              : () => modDegistir(false),
                          icon: const Icon(Icons.remove_red_eye),
                          label: const Text('Çevremi Tanı'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: !yaziOkumaModu
                                ? const Color(0xFFD9AD86)
                                : const Color(0xFFF4E9DC),
                            foregroundColor:
                                const Color(0xFF481E2B),
                            minimumSize: const Size(0, 55),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: analizEdiliyor
                              ? null
                              : () => modDegistir(true),
                          icon: const Icon(Icons.text_fields),
                          label: const Text('Yazıları Oku'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: yaziOkumaModu
                                ? const Color(0xFFD9AD86)
                                : const Color(0xFFF4E9DC),
                            foregroundColor:
                                const Color(0xFF481E2B),
                            minimumSize: const Size(0, 55),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: kameraKontrolcusu != null &&
                          kameraKontrolcusu!.value.isInitialized
                      ? Center(
                          child: AspectRatio(
                            aspectRatio:
                                kameraKontrolcusu!.value.aspectRatio,
                            child: CameraPreview(kameraKontrolcusu!),
                          ),
                        )
                      : const Center(
                          child: Text(
                            'Kamera kullanılamıyor.',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                ),

                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    yaziOkumaModu
                        ? 'Okumak istediğin yazıyı kameraya göster veya galeriden seç.'
                        : 'Çevrendeki nesneleri kameraya göster veya galeriden fotoğraf seç.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                  ),
                ),

                if (analizEdiliyor)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Column(
                      children: [
                        CircularProgressIndicator(
                          color: Color(0xFFD9AD86),
                        ),
                        SizedBox(height: 10),
                        Text(
                          'İçerik analiz ediliyor...',
                          style: TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),

                if (sonucMetni.isNotEmpty)
                  Container(
                    constraints: const BoxConstraints(
                      maxHeight: 130,
                    ),
                    margin: const EdgeInsets.all(12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4E9DC),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: SingleChildScrollView(
                      child: Text(
                        sonucMetni,
                        style: const TextStyle(
                          color: Color(0xFF481E2B),
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),

                if (sonucMetni.isNotEmpty)
                  ElevatedButton.icon(
                    onPressed: seslendiriliyor
                        ? () => sesMotoru.stop()
                        : () => sesliOku(sonucMetni),
                    icon: Icon(
                      seslendiriliyor
                          ? Icons.stop
                          : Icons.volume_up,
                    ),
                    label: Text(
                      seslendiriliyor
                          ? 'Sesi Durdur'
                          : 'Tekrar Dinle',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF4E9DC),
                      foregroundColor: const Color(0xFF481E2B),
                    ),
                  ),

                if (hataMesaji.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      hataMesaji,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                      ),
                    ),
                  ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton.icon(
                          onPressed:
                              analizEdiliyor ? null : fotografCek,
                          icon: const Icon(Icons.camera_alt),
                          label: Text(
                            analizEdiliyor
                                ? 'İşleniyor...'
                                : yaziOkumaModu
                                    ? 'Fotoğraf Çek ve Oku'
                                    : 'Fotoğraf Çek ve Tanı',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                const Color(0xFFD9AD86),
                            foregroundColor:
                                const Color(0xFF481E2B),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: OutlinedButton.icon(
                          onPressed: analizEdiliyor
                              ? null
                              : galeridenFotografSec,
                          icon: const Icon(Icons.photo_library),
                          label: const Text(
                            'Galeriden Fotoğraf Seç',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor:
                                const Color(0xFFF4E9DC),
                            side: const BorderSide(
                              color: Color(0xFFD9AD86),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
