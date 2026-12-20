import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class MetinTanimaServisi {
  final TextRecognizer _metinTaniyici =
      TextRecognizer(script: TextRecognitionScript.latin);

  Future<String> fotografdakiMetniTani(String fotografYolu) async {
    try {
      print('1 - OCR başladı');

      final fotograf = InputImage.fromFilePath(fotografYolu);
      print('2 - Fotoğraf yüklendi: $fotografYolu');

      final sonuc = await _metinTaniyici.processImage(fotograf);
      print('3 - OCR tamamlandı');
      print('4 - Bulunan metin: ${sonuc.text}');

      if (sonuc.text.trim().isEmpty) {
        return 'Fotoğrafta okunabilir bir yazı bulunamadı.';
      }

      return sonuc.text;
    } catch (e) {
      print('OCR HATASI: $e');
      throw Exception('Metin tanınamadı: $e');
    }
  }

  void kapat() {
    _metinTaniyici.close();
  }
}