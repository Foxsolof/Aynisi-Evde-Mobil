import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../auth_service.dart';
import 'hesap_page.dart';

class HomeIngApi {
  static String getadres() {
    if (kIsWeb) {
      return 'https://localhost:7100/api/HomeIng';
    } else if (Platform.isAndroid) {
      return 'https://localhost:7100/api/HomeIng';
    } else {
      return 'https://localhost:7100/api/HomeIng';
    }
  }

  static Future _headers() async {
    final token = await AuthService.getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<List<dynamic>> evdekileriGetir() async {
    final cevap = await http.get(
      Uri.parse(getadres()),
      headers: await _headers(),
    );
    if (cevap.statusCode != 200) {
      throw Exception('Sunucu hatası: ${cevap.statusCode}');
    }
    return jsonDecode(cevap.body) as List<dynamic>;
  }

  static Future<List<dynamic>> tumMalzemeleriGetir() async {
    final cevap = await http.get(Uri.parse('${getadres()}/all'));
    if (cevap.statusCode != 200) {
      throw Exception('Malzemeler alınamadı: ${cevap.statusCode}');
    }
    return jsonDecode(cevap.body) as List<dynamic>;
  }

  static Future<void> malzemeKaydet(int ingredientId, double amount) async {
    final cevap = await http.post(
      Uri.parse(getadres()),
      headers: await _headers(),
      body: jsonEncode({
        'ingredient_id': ingredientId,
        'amount': amount,
      }),
    );
    if (cevap.statusCode != 200) {
      throw Exception('Kaydedilemedi: ${cevap.statusCode}');
    }
  }

  static Future<void> malzemeSil(int ingredientId) async {
    final cevap = await http.delete(
      Uri.parse('${getadres()}/$ingredientId'),
      headers: await _headers(),
    );
    if (cevap.statusCode != 200) {
      throw Exception('Silinemedi: ${cevap.statusCode}');
    }
  }
}//api end


class DolabimPage extends StatefulWidget {
  const DolabimPage({super.key});

  @override
  State<DolabimPage> createState() => _DolabimPageState();
}

class _DolabimPageState extends State<DolabimPage> {
  late Future<bool> futureGirisKontrol;
  late Future<List<dynamic>> futureEvdekiler;
  late Future<List<dynamic>> futureTumMalzemeler;

  int? _secilenMalzemeId;
  final miktarCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    AuthService.girisDurumu.addListener(_girisDegisti);
    _verileriYenile();
  }
  void _girisDegisti() { 
    if (mounted) {
      setState(() {
        _verileriYenile();
      });
    }
  }

  void _verileriYenile() {
    futureGirisKontrol = AuthService.isLoggedIn();
    futureEvdekiler = HomeIngApi.evdekileriGetir();
    futureTumMalzemeler = HomeIngApi.tumMalzemeleriGetir();
  }

  @override
  void dispose() {
    AuthService.girisDurumu.removeListener(_girisDegisti);
    miktarCtrl.dispose();
    super.dispose();
  }

  Future<void> _ekle() async {
    final miktar = double.tryParse(miktarCtrl.text.replaceAll(',', '.'));
    if (_secilenMalzemeId == null || miktar == null || miktar <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Malzeme seçip geçerli bir miktar girin.')),
      );
      return;
    }

    await HomeIngApi.malzemeKaydet(_secilenMalzemeId!, miktar);
    miktarCtrl.clear();
    setState(() {
      _secilenMalzemeId = null;
      _verileriYenile();
    });
  }

  Future<void> _sil(int ingredientId) async {
    await HomeIngApi.malzemeSil(ingredientId);
    setState(() {
      _verileriYenile();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Evdeki Malzemelerim'),
        backgroundColor: Colors.green.shade400,
      ),
      body: FutureBuilder<bool>(
        future: futureGirisKontrol,
        builder: (context, girisSnapshot) {
          if (girisSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (girisSnapshot.data != true) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock, size: 64, color: Colors.deepPurpleAccent),
                  const SizedBox(height: 12),
                  const Text(
                    'Evdeki malzemeleri görmek için giriş yapmalısınız.',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const HesapPage()),
                      );
                      setState(() => _verileriYenile());
                    },
                    child: const Text('Giriş Sayfasına Git'),
                  ),
                ],
              ),
            );
          }

          return FutureBuilder<List<dynamic>>(
            future: Future.wait([futureEvdekiler, futureTumMalzemeler]),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              } else if (snapshot.hasError) {
                return Center(
                  child: Text(
                    "Hata Oluştu: ${snapshot.error}\n(Lütfen API'nin açık olduğundan emin olun)",
                    textAlign: TextAlign.center,
                  ),
                );
              }

              final evdekiler = snapshot.data![0] as List<dynamic>;
              final tumMalzemeler = snapshot.data![1] as List<dynamic>;

              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 400,
                        padding: const EdgeInsets.all(16.0),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.deepPurpleAccent, width: 1),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              "Malzeme Ekle / Güncelle",
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.deepPurpleAccent,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 10),
                            DropdownButtonFormField<int>(
                              value: _secilenMalzemeId,
                              isExpanded: true,
                              hint: const Text('Malzeme seçin'),
                              items: tumMalzemeler.map((m) {
                                return DropdownMenuItem<int>(
                                  value: m['ingredient_id'] as int,
                                  child: Text("${m['name']} (${m['unit']})"),
                                );
                              }).toList(),
                              onChanged: (val) => setState(() => _secilenMalzemeId = val),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: miktarCtrl,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      hintText: 'Miktar girin',
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                TextButton(
                                  onPressed: _ekle,
                                  child: const Text(
                                    "Kaydet",
                                    style: TextStyle(
                                      fontSize: 18,
                                      color: Colors.deepPurpleAccent,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        width: 400,
                        padding: const EdgeInsets.all(16.0),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.deepPurpleAccent, width: 1),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              "Dolabımdaki Malzemeler:",
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.deepPurpleAccent,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 10),
                            if (evdekiler.isEmpty)
                              const Text("Henüz kayıtlı malzeme yok.")
                            else
                              for (var item in evdekiler)
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "\u{1F962} ${item['amount']} ${item['unit']} ${item['name']}",
                                      style: const TextStyle(
                                        fontSize: 16,
                                        color: Colors.deepPurpleAccent,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete, color: Colors.red),
                                      onPressed: () => _sil(item['ingredient_id'] as int),
                                    ),
                                  ],
                                ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}