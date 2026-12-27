import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../tema.dart';
import 'package:http/http.dart' as http;
import 'recipe.dart'; 
import '../auth_service.dart';


// 1. API Servisi (Fonksiyon adı ve veri tipi güncellendi)
class ApiServisi {
  //static const _adres = 'https://10.0.2.2:7100/api/Recipes'; //  'https://localhost:7100/api/Recipes';
  static String getadres(){
   if(kIsWeb){
    return 'https://localhost:7100/api';
   }
   else if(Platform.isAndroid){
      return 'https://localhost:7100/api';
   }
   else{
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

  static Future<List<Recipe>> tarifleriGetir() async {
    
    final cevap = await http.get(Uri.parse('${getadres()}/Recipes'));
    if (cevap.statusCode != 200) {
      throw Exception('Sunucu hatası: ${cevap.statusCode}');
    }
    final List<dynamic> jsonListesi = jsonDecode(cevap.body);
    return jsonListesi
        .map((eleman) => Recipe.fromJson(eleman as Map<String, dynamic>))
        .toList();
  }
  static Future<bool> FavoriUpdate(int recipe_id) async {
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
    AuthService.tarifGuncelleme.value++;
    return jsonDecode(cevap.body)['isFavorited'] as bool;
  }
  static Future<Set<int>> FavorileriGetir() async {
    final token = await AuthService.getToken();
    if (token == null) return {}; // Giriş yapılmadıysa boş küme dön

    final cevap = await http.get(
      Uri.parse('${getadres()}/Favori'),
      headers: await _headers(),
    );
    if (cevap.statusCode != 200) {
      return {};
    }
    final List<dynamic> jsonListesi = jsonDecode(cevap.body);
    return jsonListesi
        .map((e) => (e['recipe_id'] ?? e['recipeid'] ?? e['recipeId'] ?? 0) as int)
        .where((id) => id != 0)
        .toSet();
  }
}


class YemekPage extends StatefulWidget {
  final Function (int index, {String? arananYemek}) onSekmeDegistir;
  final String? Ilkyemek;
  const YemekPage({super.key,this.Ilkyemek,required this.onSekmeDegistir});

  @override
  State<YemekPage> createState() => _YemekPageState();
}

class _YemekPageState extends State<YemekPage> {
  
  late Future<List<Recipe>> futureTarifler;

final arama = TextEditingController();
String _aramaMetni="";
@override
void didUpdateWidget(covariant YemekPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Kullanıcı HomeSearchten bu sayfaya gelirse güncelle geçmemize yarar
    if (widget.Ilkyemek != oldWidget.Ilkyemek) {
      setState(() {
        _aramaMetni = widget.Ilkyemek ?? "";
        arama.text = _aramaMetni;
      });
    }
    ApiServisi.FavorileriGetir().then((idler) {
      if (mounted) setState(() => _favoriIdler = idler);
    });
  }



@override
void dispose(){
  arama.dispose();
  
  super.dispose();
}


Set<int> _favoriIdler = {};

  @override
  void initState() {
    super.initState();
    futureTarifler = ApiServisi.tarifleriGetir(); 
    ApiServisi.FavorileriGetir().then((idler) {
      if (mounted) setState(() => _favoriIdler = idler);
    });
  }

  
  String fotourl(String url) {
  if (!url.contains("/embed/")) {
    return "https://yemeksepeti.dhmedia.io/image/fd-tr/Products/24324517.jpg";
  }

  try {
    final videoId = url.split("/embed/")[1].split("?")[0].split("&")[0];
    return "https://img.youtube.com/vi/$videoId/hqdefault.jpg";
  } catch (e) {
    return "https://yemeksepeti.dhmedia.io/image/fd-tr/Products/24324517.jpg";
  }
}

  String malzemeleriFormatla(List<dynamic> ingredients) {
    String emote = "\u{1F962}";
    String sonuc = "";
    for (var ing in ingredients) {
      // Örn: "10 Litre Mavi Kula"
      sonuc += "$emote ${ing.amount} ${ing.unit} ${ing.name}\n";
    }
    return sonuc.isEmpty ? "Malzeme bulunamadı" : sonuc;
  }

  
  String satirla(String talimat) {
    String yeni = "1. ";
    int count = 1;
    for (int i = 0; i < talimat.length; i++) {
      yeni += talimat[i];
      if (talimat[i] == "\n") {
        count++;
        yeni += "$count. ";
      }
    }
    return yeni;
  }





Future<void> _Update(int recipe_id) async {
    if (recipe_id == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hata: Tarif ID değeri 0 geliyor! (Recipe.fromJson kontrol edin)')),
      );
      return;
    }
    try {
      final eklendiMi = await ApiServisi.FavoriUpdate(recipe_id);
      setState(() {
        eklendiMi ? _favoriIdler.add(recipe_id) : _favoriIdler.remove(recipe_id);
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Favori hatası: $e')),
      );
    }
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tarif'),
      ),
      
      body: FutureBuilder<List<Recipe>>(
        future: futureTarifler,
        builder: (context, snapshot) {
          
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } 
          
          else if (snapshot.hasError) {
            return Center(child: Text("Hata Oluştu: ${snapshot.error}\n(Lütfen API'nin açık olduğundan emin olun)"));
          } 
          
          else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("Hiç yemek tarifi bulunamadı."));
          }

          final tarifler = snapshot.data!;
          final yemek;
          if(arama==null || arama.text==null ||arama.text=="")
          yemek = tarifler[0]; // Burada 0 yerine 1,2,3 felan yazarsanız ona göre gelen 
          //Yemek değişiyor ama fotoğraf değişmiyor sonra video olacağı için çok dikkate alınmadı.!
          else{
            final bulunanlar= tarifler.where((t)=>t.recipeName.toUpperCase().contains(arama.text.toUpperCase())).toList();
            if(bulunanlar.isNotEmpty)
            yemek=bulunanlar.first;
            else
          yemek=tarifler[0];
          }

          return Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(mainAxisAlignment: MainAxisAlignment.center,children: [

SizedBox(width: 220,child: 
                  TextField(controller: arama,
                  maxLines: null,
                  onSubmitted: (value) {
                    setState(() {
                      
                    });
                  },
      decoration: InputDecoration(
        isDense: true,
        prefixIcon: const Icon(Icons.search),
        hintText: 'Yemek adını girin',
      ),
    ),), 
    TextButton(onPressed:(){ setState(() {
      
    });}, child: Text("Ara", style: const TextStyle(fontSize: 18, color: Renkler.ana, fontWeight: FontWeight.bold))),
   

                  ],),
                                 Text(yemek.recipeName, style: const TextStyle(fontSize: 22, color: Renkler.yazi, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: 400,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Image.network(fotourl(yemek.recipe_video), fit: BoxFit.cover),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: 400,
                    padding: const EdgeInsets.all(16.0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Renkler.cizgi),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Align(
                          alignment: Alignment.centerRight,
                          child: Text("Ali Efe SONMEZ", style: TextStyle(fontSize: 15, color: Renkler.yazi)),
                        ),
                         Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
    onPressed: () => _Update(yemek.recipeId),
    icon: Icon(
      Icons.star,
      color: _favoriIdler.contains(yemek.recipeId) ? Colors.amber : Colors.grey,
    ),
  )
                        ),
                        Text("${yemek.recipeName} için gerekli malzemeler:", style: const TextStyle(fontSize: 18, color: Renkler.yazi, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 5),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(malzemeleriFormatla(yemek.ingredients), style: const TextStyle(fontSize: 16, color: Renkler.yazi)),
                        ),
                        const SizedBox(height: 10),
                        Text("${yemek.recipeName} Yapılışı:", style: const TextStyle(fontSize: 18, color: Renkler.yazi, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 5),
                        Text(satirla(yemek.recipeText), style: const TextStyle(fontSize: 16, color: Renkler.yazi)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          widget.onSekmeDegistir(2);
        },
        child: const Text('Geri'),
      ),
    );
  }
}