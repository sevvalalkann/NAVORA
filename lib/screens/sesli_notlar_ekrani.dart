
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/ses_servisi.dart';

class SesliNotlarEkrani extends StatefulWidget {
  const SesliNotlarEkrani({super.key});

  @override
  State<SesliNotlarEkrani> createState() => _SesliNotlarEkraniState();
}

class _SesliNotlarEkraniState extends State<SesliNotlarEkrani> {
  static const Color bordo = Color(0xFF481E2B);
  static const Color bakir = Color(0xFFA65D43);
  static const Color bej = Color(0xFFF4E9DC);

  final SesServisi sesServisi = SesServisi();
  final FlutterTts tts = FlutterTts();
  final TextEditingController notController = TextEditingController();

  final List<String> notlar = [];

  bool dinliyor = false;
  bool yukleniyor = false;
  bool kayitlarYukleniyor = true;

  @override
  void initState() {
    super.initState();
    tts.setLanguage('tr-TR');
    notlariYukle();
  }

  // KAYITLI NOTLARI TELEFONDAN YUKLE
  Future<void> notlariYukle() async {
    final prefs = await SharedPreferences.getInstance();
    final kayitliNotlar = prefs.getStringList('navora_sesli_notlar') ?? [];

    if (!mounted) return;

    setState(() {
      notlar
        ..clear()
        ..addAll(kayitliNotlar);
      kayitlarYukleniyor = false;
    });
  }

  // NOTLARI TELEFONA KAYDET
  Future<void> notlariTelefonaKaydet() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList(
      'navora_sesli_notlar',
      notlar,
    );
  }

  // MIKROFONU AC
  Future<void> mikrofonuAc() async {
    setState(() {
      dinliyor = true;
      yukleniyor = true;
    });

    await tts.stop();

    await sesServisi.dinlemeyiBaslat(
      sonuc: (metin) {
        if (!mounted) return;

        setState(() {
          notController.text = metin;
          dinliyor = false;
          yukleniyor = false;
        });
      },
    );

    if (mounted) {
      setState(() {
        yukleniyor = false;
        dinliyor = sesServisi.dinlemeAktif;
      });
    }
  }

  // NOTU KAYDET
  Future<void> notuKaydet() async {
    final metin = notController.text.trim();

    if (metin.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Önce bir not yazmalısın.'),
        ),
      );
      return;
    }

    setState(() {
      notlar.insert(0, metin);
      notController.clear();
    });

    await notlariTelefonaKaydet();

    if (!mounted) return;

    await tts.speak('Notun kaydedildi.');
  }

  // NOTU DINLE
  Future<void> notuDinle(String metin) async {
    await tts.stop();
    await tts.speak(metin);
  }

  // NOTU SIL
  Future<void> notuSil(int index) async {
    setState(() {
      notlar.removeAt(index);
    });

    await notlariTelefonaKaydet();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Not silindi.'),
      ),
    );
  }

  @override
  void dispose() {
    sesServisi.kapat();
    tts.stop();
    notController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bej,
      appBar: AppBar(
        backgroundColor: bordo,
        foregroundColor: Colors.white,
        title: const Text('Sesli Notlar'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.mic,
                size: 65,
                color: bordo,
              ),

              const SizedBox(height: 12),

              const Text(
                'Notunu Seslendir',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: bordo,
                ),
              ),

              const SizedBox(height: 18),

              TextField(
                controller: notController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText:
                      'Notunu buraya yazabilir veya seslendirebilirsin...',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              ElevatedButton.icon(
                onPressed: yukleniyor ? null : mikrofonuAc,
                icon: Icon(
                  dinliyor ? Icons.mic : Icons.mic_none,
                ),
                label: Text(
                  dinliyor
                      ? 'Dinleniyor...'
                      : 'Konuşarak Not Oluştur',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: bakir,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(16),
                ),
              ),

              const SizedBox(height: 10),

              ElevatedButton.icon(
                onPressed: notuKaydet,
                icon: const Icon(Icons.save),
                label: const Text('Notu Kaydet'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: bordo,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(16),
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'Kaydedilen Notlarım',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: bordo,
                ),
              ),

              const SizedBox(height: 10),

              Expanded(
                child: kayitlarYukleniyor
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: bordo,
                        ),
                      )
                    : notlar.isEmpty
                        ? const Center(
                            child: Text(
                              'Henüz kaydedilmiş notun yok.',
                            ),
                          )
                        : ListView.builder(
                            itemCount: notlar.length,
                            itemBuilder: (context, index) {
                              return Card(
                                color: Colors.white,
                                child: ListTile(
                                  title: Text(notlar[index]),
                                  leading: const Icon(
                                    Icons.note_alt,
                                    color: bakir,
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Notu dinle',
                                        icon: const Icon(
                                          Icons.volume_up,
                                          color: bordo,
                                        ),
                                        onPressed: () =>
                                            notuDinle(notlar[index]),
                                      ),
                                      IconButton(
                                        tooltip: 'Notu sil',
                                        icon: const Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                        ),
                                        onPressed: () =>
                                            notuSil(index),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
