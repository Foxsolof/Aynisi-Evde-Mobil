import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../auth_service.dart';
import 'recipe.dart';

class ApiServisi {
  static Future<List> tumMalzemeleriGetir() async {
    final cevap = await http.get(Uri.parse('${AuthService.baseUrl}/api/HomeIng/all'));
    if (cevap.statusCode != 200) return [];
    final List<dynamic> jsonListesi = jsonDecode(cevap.body);
    return jsonListesi.cast();
  }

  static Future<String?> tariflereEkle(String recipeName, String recipeVideoUrl,
      String recipetex, List<Ingredient> malzemeler,List<int> kategoriIdler) async {
    if (!await AuthService.isLoggedIn()) {
      return 'Tarif eklemek için önce Hesap sekmesinden giriş yapın.';
    }
    try {
      final recipeData = Recipe(
        recipeId: 0,
        recipeName: recipeName,
        recipeText: recipetex,
        ingredients: malzemeler,
        
      );

      final response = await http.post(
        Uri.parse('${AuthService.baseUrl}/api/Recipes'),
        headers: await AuthService.authHeaders(),
        body: jsonEncode({
          ...recipeData.toJson(),
          'recipe_video': recipeVideoUrl,
          'category_ids': kategoriIdler,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        AuthService.tarifGuncelleme.value++;
        return null;
      }
      if (response.statusCode == 401) {
        await AuthService.logout();
        return 'Oturum süresi doldu, Hesap sekmesinden tekrar giriş yapın.';
      }
      return 'Tarif eklenemedi (${response.statusCode}): ${response.body}';
    } catch (e) {
      return 'Bağlantı hatası: $e';
    }
  }
  static Future<List> tumKategorileriGetir() async {
    final cevap = await http.get(Uri.parse('${AuthService.baseUrl}/api/Recipes/categories'));
    if (cevap.statusCode != 200) return [];
    final List<dynamic> jsonListesi = jsonDecode(cevap.body);
    return jsonListesi.cast();
  }
}

class YemekEklePage extends StatefulWidget {
  const YemekEklePage({super.key});

  @override
  State<YemekEklePage> createState() => _YemekEklePageState();
}

class _YemekEklePageState extends State<YemekEklePage> {
  final recipename_control = TextEditingController();
  final recipevideo_control = TextEditingController();
  final reciperecp_control = TextEditingController();
  final miktarCtrl = TextEditingController();

  List tumMalzemeler = [];
  List<Ingredient> secilenMalzemeler = [];
  int? _secilenMalzemeId;

  @override
  void dispose() {
    recipename_control.dispose();
    recipevideo_control.dispose();
    reciperecp_control.dispose();
    miktarCtrl.dispose();
    super.dispose();
  }
List tumKategoriler = [];
List<int> secilenKategoriIdler = [];

  @override
  void initState() {
    super.initState();
    ApiServisi.tumMalzemeleriGetir().then((liste) {
      if (mounted) setState(() => tumMalzemeler = liste);
    });
    ApiServisi.tumKategorileriGetir().then((liste) {
    if (mounted) setState(() => tumKategoriler = liste);
  });
  }

  void _ekle() {
    if (_secilenMalzemeId == null) return;
    final miktar = double.tryParse(miktarCtrl.text.trim().replaceAll(',', '.'));
    if (miktar == null || miktar <= 0) return;

    final m = tumMalzemeler.firstWhere((e) => e['ingredient_id'] == _secilenMalzemeId);
    final ad = m['name'].toString();
    final unit = m['unit'].toString();

    setState(() {
      secilenMalzemeler.removeWhere((i) => i.name == ad && i.unit == unit);
      secilenMalzemeler.add(Ingredient(name: ad, amount: miktar, unit: unit));
      miktarCtrl.clear();
      _secilenMalzemeId = null;
    });
  }

  void _sil(int index) {
    setState(() => secilenMalzemeler.removeAt(index));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Yemekler Sayfası (API)'),
        backgroundColor: Colors.green.shade400,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Container(
            width: 400,
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.deepPurpleAccent, width: 1),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    "Tarif Giren Kisi",
                    style: TextStyle(fontSize: 15, color: Colors.deepPurpleAccent),
                  ),
                ),
                const Text(
                  "Yemek Adı:",
                  style: TextStyle(fontSize: 22, color: Colors.deepPurpleAccent, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: recipename_control,
                  maxLines: null,
                  decoration: const InputDecoration(
                    hintText: 'Yemek Adini girin',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 15),
                const Text(
                  "Yemek Video:",
                  style: TextStyle(fontSize: 22, color: Colors.deepPurpleAccent, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: recipevideo_control,
                  maxLines: null,
                  decoration: const InputDecoration(
                    hintText: 'Yemek video linkini girin',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  "Malzeme Ekle / Güncelle",
                  style: TextStyle(fontSize: 18, color: Colors.deepPurpleAccent, fontWeight: FontWeight.bold),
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
                        "Ekle",
                        style: TextStyle(fontSize: 18, color: Colors.deepPurpleAccent, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                const Text(
                  "Eklenen Malzemeler:",
                  style: TextStyle(fontSize: 18, color: Colors.deepPurpleAccent, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 5),
                if (secilenMalzemeler.isEmpty)
                  const Text("Henüz malzeme eklenmedi.")
                else
                  for (int i = 0; i < secilenMalzemeler.length; i++)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "\u{1F962} ${secilenMalzemeler[i].amount} ${secilenMalzemeler[i].unit} ${secilenMalzemeler[i].name}",
                          style: const TextStyle(fontSize: 16, color: Colors.deepPurpleAccent),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _sil(i),
                        ),
                      ],
                    ),
                const SizedBox(height: 15),
                const Text(
                  "Yemegin Yapilisi:",
                  style: TextStyle(fontSize: 18, color: Colors.deepPurpleAccent, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 5),
                TextField(
                  controller: reciperecp_control,
                  keyboardType: TextInputType.multiline,
                  maxLines: null,
                  decoration: const InputDecoration(
                    hintText: 'Yemek tarifini giriniz',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 15),
                  const Text(
                    "Kategoriler:",
                    style: TextStyle(fontSize: 18, color: Colors.deepPurpleAccent, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (tumKategoriler.isEmpty)
                    const Text("Kategori bulunamadı.")
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: tumKategoriler.map((kat) {
                        final int katId = kat['category_id'] as int;
                        final String katAdi = kat['category_name'].toString();
                        final bool secili = secilenKategoriIdler.contains(katId);

                        return FilterChip(
                          label: Text(katAdi),
                          selected: secili,
                          selectedColor: Colors.green.shade200,
                          onSelected: (bool value) {
                            setState(() {
                              if (value) {
                                secilenKategoriIdler.add(katId);
                              } else {
                                secilenKategoriIdler.remove(katId);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                const SizedBox(height: 15),
                TextButton(
                  onPressed: () async {
                    final hata = await ApiServisi.tariflereEkle(
                      recipename_control.text,
                      recipevideo_control.text,
                      reciperecp_control.text,
                      secilenMalzemeler,
                      secilenKategoriIdler,
                    );
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(hata ?? 'Tarif gönderildi, admin onayından sonra yayınlanacak.'),
                    ));
                    if (hata == null) {
                      recipename_control.clear();
                      recipevideo_control.clear();
                      reciperecp_control.clear();
                      setState(() => secilenMalzemeler.clear());
                      secilenKategoriIdler.clear();
                    }
                  },
                  child: const Text(
                    "TarifEkle",
                    style: TextStyle(fontSize: 18, color: Colors.deepPurpleAccent, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}