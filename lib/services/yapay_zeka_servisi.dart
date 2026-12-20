
import 'dart:io';

import 'package:firebase_ai/firebase_ai.dart';

class YapayZekaServisi {
  final GenerativeModel _model =
      FirebaseAI.googleAI().generativeModel(
    model: 'gemini-4-hydrogen',
  );

  Future<String> fotografiAcikla(String fotografYolu) async {
    final fotograf = await File(fotografYolu).readAsBytes();

    final fotografVerisi = InlineDataPart(
      'image/jpeg',
      fotograf,
    );

    final aciklamaIstegi = TextPart(
      'Bu fotoğrafı görme engelli bir kullanıcı için Türkçe '
      'olarak açıkla. Görünen nesneleri, ortamı ve önemli '
      'ayrıntıları sade ve anlaşılır şekilde anlat. '
      'Emin olmadığın şeyleri kesinmiş gibi söyleme.',
    );

    final cevap = await _model.generateContent([
      Content.multi([
        aciklamaIstegi,
        fotografVerisi,
      ]),
    ]);

    return cevap.text ?? 'Fotoğraf açıklanamadı.';
  }
}
