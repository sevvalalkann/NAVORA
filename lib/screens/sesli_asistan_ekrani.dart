
import 'package:flutter/material.dart';
import '../services/ses_servisi.dart';

class SesliAsistanEkrani extends StatefulWidget {
  const SesliAsistanEkrani({super.key});

  @override
  State<SesliAsistanEkrani> createState() => _SesliAsistanEkraniState();
}

class _SesliAsistanEkraniState extends State<SesliAsistanEkrani> {
  final SesServisi _sesServisi = SesServisi();

  String taninanMetin = '';
  bool dinleniyor = false;
  bool hazirlaniyor = false;
  String durumMesaji = 'Konuşmak için mikrofon düğmesine bas.';

  Future<void> mikrofonuBaslat() async {
    setState(() {
      hazirlaniyor = true;
      durumMesaji = 'Mikrofon hazırlanıyor...';
    });

    final hazir = await _sesServisi.baslat();

    if (!mounted) return;

    setState(() {
      hazirlaniyor = false;
    });

    if (!hazir) {
      setState(() {
        durumMesaji = 'Ses tanıma kullanılamıyor. Mikrofon iznini kontrol et.';
      });
      return;
    }

    await _sesServisi.dinlemeyiBaslat(
      sonuc: (metin) {
        if (!mounted) return;

        setState(() {
          taninanMetin = metin;
          durumMesaji = metin.isEmpty
              ? 'Seni dinliyorum...'
              : 'Konuşman algılandı.';
        });
      },
    );

    if (!mounted) return;

    setState(() {
      dinleniyor = _sesServisi.dinlemeAktif;
      durumMesaji = 'Seni dinliyorum...';
    });
  }

  Future<void> mikrofonuDurdur() async {
    await _sesServisi.dinlemeyiDurdur();

    if (!mounted) return;

    setState(() {
      dinleniyor = false;
      durumMesaji = 'Dinleme tamamlandı.';
    });
  }

  @override
  void dispose() {
    _sesServisi.kapat();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const bordo = Color(0xFF481E2B);
    const bakir = Color(0xFFA65D43);
    const bej = Color(0xFFF4E9DC);

    return Scaffold(
      backgroundColor: bej,
      appBar: AppBar(
        title: const Text(
          'Sesli Asistan',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: bordo,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.record_voice_over,
              size: 90,
              color: bordo,
            ),
            const SizedBox(height: 24),
            const Text(
              'NAVORA Sesli Asistan',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: bordo,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              durumMesaji,
              style: const TextStyle(
                fontSize: 16,
                color: bordo,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 35),
            GestureDetector(
              onTap: hazirlaniyor
                  ? null
                  : dinleniyor
                      ? mikrofonuDurdur
                      : mikrofonuBaslat,
              child: CircleAvatar(
                radius: 48,
                backgroundColor: dinleniyor ? bakir : bordo,
                child: hazirlaniyor
                    ? const CircularProgressIndicator(
                        color: Colors.white,
                      )
                    : Icon(
                        dinleniyor ? Icons.stop : Icons.mic,
                        size: 45,
                        color: Colors.white,
                      ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              dinleniyor ? 'Dinlemeyi durdur' : 'Konuşmaya başla',
              style: const TextStyle(
                color: bordo,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 35),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: bakir),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Algılanan konuşma:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: bordo,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    taninanMetin.isEmpty
                        ? 'Henüz konuşma algılanmadı.'
                        : taninanMetin,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
