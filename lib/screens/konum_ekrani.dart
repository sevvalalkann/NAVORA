
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:url_launcher/url_launcher.dart';

class KonumEkrani extends StatefulWidget {
  final String? baslangicAramaTuru;

  const KonumEkrani({
    super.key,
    this.baslangicAramaTuru,
  });

  @override
  State<KonumEkrani> createState() => _KonumEkraniState();
}

class _KonumEkraniState extends State<KonumEkrani> {
  static const Color bordo = Color(0xFF481E2B);
  static const Color bakir = Color(0xFFA65D43);
  static const Color acikBakir = Color(0xFFD9AD86);
  static const Color bej = Color(0xFFF4E9DC);

  final FlutterTts sesMotoru = FlutterTts();
  final Geocoding geocoding = Geocoding();
  final TextEditingController hedefController =
      TextEditingController();

  bool yukleniyor = false;
  bool aramaYapiliyor = false;

  Position? mevcutKonum;
  String adres = '';
  String hataMesaji = '';

  @override
  void initState() {
    super.initState();
    sesMotorunuHazirla();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.baslangicAramaTuru != null) {
        yakinYerleriAra(widget.baslangicAramaTuru!);
      }
    });
  }

  Future<void> sesMotorunuHazirla() async {
    await sesMotoru.setLanguage('tr-TR');
    await sesMotoru.setSpeechRate(0.45);
    await sesMotoru.setVolume(1.0);
  }

  // KONUMU BUL
  Future<void> konumuBul() async {
    if (!mounted) return;

    setState(() {
      yukleniyor = true;
      hataMesaji = '';
      adres = '';
    });

    try {
      bool hizmetAcik =
          await Geolocator.isLocationServiceEnabled();

      if (!hizmetAcik) {
        throw Exception('Cihazın konum hizmeti kapalı.');
      }

      LocationPermission izin =
          await Geolocator.checkPermission();

      if (izin == LocationPermission.denied) {
        izin = await Geolocator.requestPermission();
      }

      if (izin == LocationPermission.denied) {
        throw Exception('Konum izni verilmedi.');
      }

      if (izin == LocationPermission.deniedForever) {
        throw Exception(
          'Konum izni ayarlardan açılmalıdır.',
        );
      }

      final Position konum =
          await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      String bulunanAdres = 'Adres bilgisi alınamadı.';

      try {
        final adresler =
            await geocoding.placemarkFromCoordinates(
          konum.latitude,
          konum.longitude,
        );

        if (adresler.isNotEmpty) {
          final yer = adresler.first;

          bulunanAdres = [
            yer.street,
            yer.subLocality,
            yer.locality,
            yer.administrativeArea,
          ].where((parca) =>
              parca != null && parca.trim().isNotEmpty
          ).join(', ');
        }
      } catch (e) {
        debugPrint('ADRES BULMA HATASI: $e');
      }

      if (!mounted) return;

      setState(() {
        mevcutKonum = konum;
        adres = bulunanAdres;
        yukleniyor = false;
      });

      await sesMotoru.speak(
        'Konumunuz bulundu. $bulunanAdres',
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        hataMesaji = e.toString();
        yukleniyor = false;
      });

      await sesMotoru.speak('Konum alınamadı.');
    }
  }

  // MEVCUT KONUMU HARİTADA AÇ
  Future<void> haritadaAc() async {
    if (mevcutKonum == null) return;

    final latitude = mevcutKonum!.latitude;
    final longitude = mevcutKonum!.longitude;

    final uri = Uri.https(
      'www.google.com',
      '/maps/search/',
      {
        'api': '1',
        'query': '$latitude,$longitude',
      },
    );

    try {
      final acildi = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!acildi && mounted) {
        setState(() {
          hataMesaji = 'Harita açılamadı.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          hataMesaji = 'Harita açılırken hata oluştu: $e';
        });
      }
    }
  }

  // YÜRÜYÜŞ ROTASI OLUŞTUR
  Future<void> yuruyusRotasiOlustur() async {
    final hedef = hedefController.text.trim();

    if (hedef.isEmpty) {
      setState(() {
        hataMesaji = 'Lütfen gitmek istediğiniz yeri yazın.';
      });

      await sesMotoru.speak(
        'Lütfen gitmek istediğiniz yeri yazın.',
      );
      return;
    }

    if (mevcutKonum == null) {
      await konumuBul();
    }

    if (mevcutKonum == null || !mounted) return;

    final latitude = mevcutKonum!.latitude;
    final longitude = mevcutKonum!.longitude;

    final uri = Uri.https(
      'www.google.com',
      '/maps/dir/',
      {
        'api': '1',
        'origin': '$latitude,$longitude',
        'destination': hedef,
        'travelmode': 'walking',
      },
    );

    try {
      await sesMotoru.speak(
        '$hedef için yürüyüş rotası açılıyor.',
      );

      final acildi = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!acildi && mounted) {
        setState(() {
          hataMesaji = 'Yürüyüş rotası açılamadı.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          hataMesaji = 'Rota açılırken hata oluştu: $e';
        });
      }
    }
  }

  // YAKINDAKİ YERLERİ ARA
  Future<void> yakinYerleriAra(String yerTuru) async {
    if (aramaYapiliyor) return;

    if (mevcutKonum == null) {
      await konumuBul();
    }

    if (mevcutKonum == null || !mounted) return;

    setState(() {
      aramaYapiliyor = true;
      hataMesaji = '';
    });

    final latitude = mevcutKonum!.latitude;
    final longitude = mevcutKonum!.longitude;

    final uri = Uri.https(
      'www.google.com',
      '/maps/search/',
      {
        'api': '1',
        'query': '$yerTuru near $latitude,$longitude',
      },
    );

    try {
      await sesMotoru.speak(
        'Yakınınızdaki $yerTuru aranıyor.',
      );

      final acildi = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!acildi && mounted) {
        setState(() {
          hataMesaji = 'Arama açılamadı.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          hataMesaji = 'Arama sırasında hata oluştu: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          aramaYapiliyor = false;
        });
      }
    }
  }

  // KATEGORİ BUTONU
  Widget kategoriButonu({
    required IconData icon,
    required String baslik,
    required String aramaTuru,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 62,
      child: ElevatedButton.icon(
        onPressed: aramaYapiliyor
            ? null
            : () => yakinYerleriAra(aramaTuru),
        icon: Icon(icon, size: 27),
        label: Text(
          baslik,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: bordo,
          elevation: 1,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(
            horizontal: 18,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: acikBakir),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    hedefController.dispose();
    sesMotoru.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bej,
      appBar: AppBar(
        title: const Text('Konum ve Yön'),
        backgroundColor: bordo,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(
            Icons.location_on_rounded,
            size: 80,
            color: bakir,
          ),

          const SizedBox(height: 12),

          const Text(
            'Konumunu Bul',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: bordo,
            ),
          ),

          const SizedBox(height: 10),

          const Text(
            'Mevcut konumunu öğren ve çevrendeki yerleri keşfet.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16),
          ),

          const SizedBox(height: 25),

          SizedBox(
            height: 58,
            child: ElevatedButton.icon(
              onPressed: yukleniyor ? null : konumuBul,
              icon: const Icon(Icons.my_location),
              label: Text(
                yukleniyor
                    ? 'Konum Bulunuyor...'
                    : 'Konumumu Bul',
                style: const TextStyle(fontSize: 17),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: bordo,
                foregroundColor: Colors.white,
              ),
            ),
          ),

          const SizedBox(height: 20),

          if (yukleniyor)
            const Center(
              child: CircularProgressIndicator(
                color: bakir,
              ),
            ),

          if (mevcutKonum != null && !yukleniyor)
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Bulunan Konum',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: bordo,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      adres.isEmpty
                          ? 'Adres bilgisi bulunamadı.'
                          : adres,
                      style: const TextStyle(fontSize: 16),
                    ),

                    const SizedBox(height: 12),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: haritadaAc,
                        icon: const Icon(Icons.map),
                        label: const Text('Haritada Aç'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: acikBakir,
                          foregroundColor: bordo,
                        ),
                      ),
                    ),

                    SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        onPressed: () {
                          sesMotoru.speak(
                            'Bulunduğunuz yer: $adres',
                          );
                        },
                        icon: const Icon(Icons.volume_up),
                        label: const Text('Tekrar Dinle'),
                        style: TextButton.styleFrom(
                          foregroundColor: bordo,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 25),

          const Text(
            'Yürüyüş Rotası',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: bordo,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Gitmek istediğin yeri yaz ve yürüyüş rotanı oluştur.',
            style: TextStyle(fontSize: 15),
          ),

          const SizedBox(height: 12),

          TextField(
            controller: hedefController,
            decoration: InputDecoration(
              hintText: 'Örn. Muş Devlet Hastanesi',
              prefixIcon: const Icon(
                Icons.location_searching,
                color: bordo,
              ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),

          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            height: 58,
            child: ElevatedButton.icon(
              onPressed: yuruyusRotasiOlustur,
              icon: const Icon(Icons.directions_walk),
              label: const Text(
                'Yürüyüş Rotası Oluştur',
                style: TextStyle(fontSize: 17),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: bakir,
                foregroundColor: Colors.white,
              ),
            ),
          ),

          const SizedBox(height: 25),

          const Text(
            'Yakınımdaki Yerler',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: bordo,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Aramak istediğin yerin kategorisini seç.',
            style: TextStyle(fontSize: 15),
          ),

          const SizedBox(height: 15),

          kategoriButonu(
            icon: Icons.local_pharmacy,
            baslik: 'Eczaneler',
            aramaTuru: 'eczane',
          ),

          const SizedBox(height: 10),

          kategoriButonu(
            icon: Icons.local_hospital,
            baslik: 'Hastaneler',
            aramaTuru: 'hastane',
          ),

          const SizedBox(height: 10),

          kategoriButonu(
            icon: Icons.shopping_cart,
            baslik: 'Marketler',
            aramaTuru: 'market',
          ),

          const SizedBox(height: 10),

          kategoriButonu(
            icon: Icons.atm,
            baslik: 'ATM\'ler',
            aramaTuru: 'ATM',
          ),

          const SizedBox(height: 10),

          kategoriButonu(
            icon: Icons.restaurant,
            baslik: 'Restoranlar',
            aramaTuru: 'restoran',
          ),

          if (aramaYapiliyor)
            const Padding(
              padding: EdgeInsets.all(15),
              child: Center(
                child: CircularProgressIndicator(
                  color: bakir,
                ),
              ),
            ),

          if (hataMesaji.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                hataMesaji,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.red,
                  fontSize: 15,
                ),
              ),
            ),

          const SizedBox(height: 20),

          const Text(
            'NAVORA • Bağımsız yaşama destek',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: bakir,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
