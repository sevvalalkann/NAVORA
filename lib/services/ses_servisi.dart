
import 'package:speech_to_text/speech_to_text.dart' as stt;

class SesServisi {
  final stt.SpeechToText _konusmaTaniyici =
      stt.SpeechToText();

  bool dinlemeAktif = false;
  bool kullanilabilir = false;

  String? turkceDilKodu;

  Future<bool> baslat() async {
    try {
      kullanilabilir = await _konusmaTaniyici.initialize(
        onStatus: (durum) {
          print('SES DURUMU: $durum');
          dinlemeAktif = _konusmaTaniyici.isListening;
        },
        onError: (hata) {
          print('SES HATASI: ${hata.errorMsg}');
          dinlemeAktif = false;
        },
      );

      if (!kullanilabilir) return false;

      final diller = await _konusmaTaniyici.locales();

      for (final dil in diller) {
        if (dil.localeId.toLowerCase().startsWith('tr')) {
          turkceDilKodu ??= dil.localeId;
        }
      }

      print('TURKCE DIL: $turkceDilKodu');

      return turkceDilKodu != null;
    } catch (e) {
      print('SERVIS HATASI: $e');
      return false;
    }
  }

  Future<void> dinlemeyiBaslat({
    required Function(String) sonuc,
  }) async {
    if (!kullanilabilir) {
      final hazir = await baslat();
      if (!hazir) return;
    }

    if (turkceDilKodu == null) return;

    try {
      await _konusmaTaniyici.listen(
        localeId: turkceDilKodu!,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 5),
        partialResults: false,
        onResult: (veri) {
          final metin = veri.recognizedWords.trim();

          if (veri.finalResult && metin.isNotEmpty) {
            print('ALGILANAN KOMUT: $metin');
            sonuc(metin);
          }
        },
      );

      dinlemeAktif = _konusmaTaniyici.isListening;
    } catch (e) {
      print('DINLEME HATASI: $e');
      dinlemeAktif = false;
    }
  }

  Future<void> dinlemeyiDurdur() async {
    await _konusmaTaniyici.stop();
    dinlemeAktif = false;
  }

  void kapat() {
    _konusmaTaniyici.cancel();
    dinlemeAktif = false;
  }
}
