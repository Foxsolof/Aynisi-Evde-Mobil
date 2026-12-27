import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../auth_service.dart';
import 'hesap_page.dart';
import 'recipe.dart';

class FavorApi {
  static String getadres() {
    if (kIsWeb) {
      return 'https://localhost:7100/api';
    } else if (Platform.isAndroid) {
      return 'https://localhost:7100/api';
    } else {
      return 'https://localhost:7100/api';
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
      Uri.parse('${getadres()}/HomeIng'),
      headers: await _headers(),
    );
    if (cevap.statusCode != 200) {
      throw Exception('Sunucu hatası: ${cevap.statusCode}');
    }
    return jsonDecode(cevap.body) as List<dynamic>;
  }

  static Future<List<dynamic>> tumMalzemeleriGetir() async {
    final cevap = await http.get(Uri.parse('${getadres()}/HomeIng/all'));
    if (cevap.statusCode != 200) {
      throw Exception('Malzemeler alınamadı: ${cevap.statusCode}');
    }
    final List<dynamic> jsonListesi = jsonDecode(cevap.body);
    return jsonListesi
      .map((e) {
        if (e is String) return e;
        final map = e as Map<String, dynamic>;
        return (map['name'] ?? map['ingredientName'] ?? map['malzemeAdi'] ?? '').toString();
      })
      .where((ad) => ad.isNotEmpty)
      .toList();
  }

  static Future<void> FavoriUpdate(int recipe_id) async {
    final cevap = await http.post(
      Uri.parse('${getadres()}/Favori'),
      headers: await _headers(),
      body: jsonEncode({
        'recipe_id': recipe_id,
      }),
    );
    if (cevap.statusCode != 200) {
      throw Exception('Kaydedilemedi: ${cevap.statusCode}');
    }
  }

  static Future<void> malzemeSil(int ingredientId) async {
    final cevap = await http.delete(
      Uri.parse('${getadres()}/HomeIng/$ingredientId'),
      headers: await _headers(),
    );
    if (cevap.statusCode != 200) {
      throw Exception('Silinemedi: ${cevap.statusCode}');
    }
  }
  static Future<List<Recipe>> tarifleriGetir() async {
    
    final cevap = await http.get(Uri.parse('${getadres()}/Recipes'));
    // 200 (OK) dışındaki her durumda hata fırlat; FutureBuilder bunu yakalar.
    if (cevap.statusCode != 200) {
      throw Exception('Sunucu hatası: ${cevap.statusCode}');
    }
    // Gelen JSON metnini listeye çevir
    final List<dynamic> jsonListesi = jsonDecode(cevap.body);
    // Her JSON elemanını Recipe nesnesine dönüştürüp liste olarak döndür
    return jsonListesi
        .map((eleman) => Recipe.fromJson(eleman as Map<String, dynamic>))
        .toList();
  }
  static Future<List<Recipe>> FavorileriGetir() async {
    
    final cevap = await http.get(Uri.parse('${getadres()}/Favori'),
    headers: await _headers(),);
    // 200 (OK) dışındaki her durumda hata fırlat; FutureBuilder bunu yakalar.
    if (cevap.statusCode != 200) {
      throw Exception('Sunucu hatası: ${cevap.statusCode}');
    }
    // Gelen JSON metnini listeye çevir
    final List<dynamic> jsonListesi = jsonDecode(cevap.body);
    return jsonListesi
        .map((e) => Recipe.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}//api end


class FavoriPage extends StatefulWidget {
  const FavoriPage({super.key});

  @override
  State<FavoriPage> createState() => _FavoriPageState();
}

class _FavoriPageState extends State<FavoriPage> {
  late Future<bool> futureGirisKontrol;
  late Future<List<dynamic>> futureEvdekiler;
  late Future<List<dynamic>> futureTumMalzemeler;
  late Future<List<dynamic>> futureTumTarifler;
  late Future<List<dynamic>> futureFavoriler;
  int? _secilenMalzemeId;
  final miktarCtrl = TextEditingController();

final arama = TextEditingController();
// Malzeme arama kutusunun kontrolcüsü
final malzemearama = TextEditingController();
String _aramaMetni="";
final Set<String> _secilenMalzemeler = {};


  @override
  void initState() {
    super.initState();
    AuthService.girisDurumu.addListener(_girisDegisti);
    AuthService.tarifGuncelleme.addListener(_favoriDegisti);
    _verileriYenile();
  }

void _girisDegisti() { 
    if (mounted) {
      setState(() {
        _verileriYenile();
      });
    }
  }
  void _favoriDegisti() { 
    if (mounted) {
      setState(() {
        _verileriYenile();
      });
    }
  }

  void _verileriYenile() {
    futureGirisKontrol = AuthService.isLoggedIn();
    futureEvdekiler = FavorApi.evdekileriGetir();
    futureTumMalzemeler = FavorApi.tumMalzemeleriGetir();
    futureTumTarifler= FavorApi.tarifleriGetir();
    futureFavoriler= FavorApi.FavorileriGetir();

  }

  @override
  void dispose() {
    AuthService.girisDurumu.removeListener(_girisDegisti);
    AuthService.tarifGuncelleme.removeListener(_favoriDegisti);
    miktarCtrl.dispose();
    super.dispose();
  }

  Future<void> _Update(recipe_id) async {
    final miktar = double.tryParse(miktarCtrl.text.replaceAll(',', '.'));
    if (_secilenMalzemeId == null || miktar == null || miktar <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Malzeme seçip geçerli bir miktar girin.')),
      );
      return;
    }

    await FavorApi.FavoriUpdate(_secilenMalzemeId!);
    miktarCtrl.clear();
    setState(() {
      _secilenMalzemeId = null;
      _verileriYenile();
    });
  }

  Future<void> _sil(int ingredientId) async {
    await FavorApi.malzemeSil(ingredientId);
    setState(() {
      _verileriYenile();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Favori Tariflerim'),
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
                    'Favori tariflerinizi görmek için giriş yapmalısınız.',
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
            future: Future.wait([futureFavoriler, futureTumMalzemeler,]),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              } else if (snapshot.hasError) {
                return Center(
                  child: Text("Hata Oluştu: ${snapshot.error}\n(Lütfen API'nin açık olduğundan emin olun)"),
                );
              } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("Henüz favori tarifiniz bulunmuyor."));
              }

              final List<Recipe> favorilerAll = snapshot.data![0] as List<Recipe>;
              final List<String> malzemelerAll = (snapshot.data![1] as List<dynamic>).map((e) => e.toString()).toList();

              final List<Recipe> filtrelenmisFavoriler = favorilerAll.where((t) {
                final isimUyuyor = arama.text.trim().isEmpty ||
                    t.recipeName.toUpperCase().contains(arama.text.trim().toUpperCase());
                final malzemeUyuyor = _secilenMalzemeler.every(
                  (secilen) => t.ingredients.any((ing) => ing.name.toUpperCase() == secilen.toUpperCase()),
                );
                return isimUyuyor && malzemeUyuyor;
              }).toList();
                
              final List<String> filtrelenmisMalzemeler = malzemelerAll
                  .where((m) => m.toLowerCase().contains(malzemearama.text.toLowerCase()))
                  .toList();

              return Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // ---------- Yemek adı arama satırı ----------
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 180,
                          child: TextField(
                            controller: arama,
                            onSubmitted: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              hintText: 'Favorilerde ara...',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => setState(() {}),
                          child: const Text(
                            "Ara",
                            style: TextStyle(fontSize: 18, color: Colors.deepPurpleAccent, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    // ---------- Malzeme seçme bölümü ----------
                    TextField(
                      controller: malzemearama,
                      decoration: const InputDecoration(
                        hintText: 'Malzeme ara ve seç...',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      height: 150,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListView.builder(
                        padding: EdgeInsets.zero,
                        itemCount: filtrelenmisMalzemeler.length,
                        itemBuilder: (context, index) {
                          final malzeme = filtrelenmisMalzemeler[index];
                          final zatenSeciliMi = _secilenMalzemeler.contains(malzeme);

                          return ListTile(
                            title: Text(malzeme),
                            trailing: Icon(
                              zatenSeciliMi ? Icons.check_box : Icons.add_box_outlined,
                              color: zatenSeciliMi ? Colors.green : Colors.grey,
                            ),
                            onTap: () {
                              setState(() {
                                if (zatenSeciliMi) {
                                  _secilenMalzemeler.remove(malzeme);
                                } else {
                                  _secilenMalzemeler.add(malzeme);
                                }
                              });
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "Seçilenler: ${_secilenMalzemeler.join(', ')}",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),

                    const SizedBox(height: 10),

                    // ---------- Filtrelenmiş favori tarif listesi ----------
                    Expanded(
                      child: filtrelenmisFavoriler.isEmpty
                          ? const Center(child: Text("Eşleşen favori tarif bulunamadı."))
                          : ListView.builder(
                              itemCount: filtrelenmisFavoriler.length,
                              itemBuilder: (context, index) {
                                final yemek = filtrelenmisFavoriler[index];
                                return Card(
                                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                  elevation: 3,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  child: ListTile(
                                    leading: const Icon(Icons.star, color: Colors.yellow),
                                    title: Text(
                                      yemek.recipeName,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                    ),
                                   
                                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}