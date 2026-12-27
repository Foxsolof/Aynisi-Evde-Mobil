import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../tema.dart';
import 'package:http/http.dart' as http;
import 'recipe.dart'; 
import '../auth_service.dart';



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
  static Future<List<dynamic>> tumMalzemeleriGetir() async {
    final cevap = await http.get(Uri.parse('${getadres()}/HomeIng/all'));
    if (cevap.statusCode != 200) {
      throw Exception('Malzemeler alınamadı: ${cevap.statusCode}');
    }
    final List<dynamic> jsonListesi = jsonDecode(cevap.body);
  return jsonListesi.map((e) {
    if (e is String) return e;
    final map = e as Map<String, dynamic>;
    return (map['name'] ?? map['ingredientName'] ?? map['malzemeAdi'] ?? '').toString();
  }).where((ad) => ad.isNotEmpty).toList();
  }
}


class Homesearch extends StatefulWidget {
  final Function (int index, {String? arananYemek}) onSekmeDegistir;
  final String? Ilkyemek;
  const Homesearch({super.key,this.Ilkyemek,required this.onSekmeDegistir});

  @override
  State<Homesearch> createState() => _YemekPageState();
}

class _YemekPageState extends State<Homesearch> {
  
  late Future<List<Recipe>> futureTarifler;
late Future<dynamic> futureTumMalzemeler;
final arama = TextEditingController();
final malzemearama = TextEditingController();
String _aramaMetni="";

@override
void didUpdateWidget(covariant Homesearch oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    if (widget.Ilkyemek != oldWidget.Ilkyemek) {
      setState(() {
        _aramaMetni = widget.Ilkyemek ?? "";
        arama.text = _aramaMetni;
      });
    }
  }

final Set<String> _secilenMalzemeler = {};
final List<String> _tumMalzemelerTest = ['Meybuz', 'Kıyma', 'Hamur','Domates','Sucuk','Seker']; // gecici olarak api gelene kadar test amacli ekledim

@override
void dispose(){
  arama.dispose();
   malzemearama.dispose(); 
AuthService.tarifGuncelleme.removeListener(_tarifleriYenile);
  super.dispose();
}

  @override
  void initState() {
    super.initState();
    AuthService.tarifGuncelleme.addListener(_tarifleriYenile);
    futureTarifler = ApiServisi.tarifleriGetir();
    futureTumMalzemeler=ApiServisi.tumMalzemeleriGetir(); 
    
  }

  void _tarifleriYenile() {
  if (!mounted) return;
  setState(() {
    futureTarifler = ApiServisi.tarifleriGetir();
    futureTumMalzemeler = ApiServisi.tumMalzemeleriGetir();
  });
}
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tarif Ara'),
      ),
      
      body:FutureBuilder<List<dynamic>>(
            future: Future.wait([futureTarifler, futureTumMalzemeler]),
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

          final tariflerxo = snapshot.data!; //Tüm hepsini tutan liste
          final List<Recipe> tariflerall =tariflerxo[0];
          final malzemelerall= tariflerxo[1] as List<dynamic>;

          final List<Recipe> tarifler = arama.text.trim().isEmpty
    ? tariflerall.where((t)=>_secilenMalzemeler.every((secilen)=>t.ingredients.any((ing)=>ing.name.toUpperCase()==secilen.toUpperCase()))).toList() 
    : tariflerall.where((t) => t.recipeName.toUpperCase().contains(arama.text.toUpperCase())).where((t)=>_secilenMalzemeler.every((secilen)=>t.ingredients.any((ing)=>ing.name.toUpperCase()==secilen.toUpperCase()))).toList(); 
   
          
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(children: [
              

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
      
    });}, child: Text("Ara", style: const TextStyle(fontSize: 18, color: Renkler.ana, fontWeight: FontWeight.bold))),],),



Column(
  children: [
    // Malzeme arama çubuğu
    TextField(
      controller: malzemearama,
      decoration: const InputDecoration(
        hintText: 'Malzeme ara ve seç...',
      ),
      onChanged: (deger) {
        setState(() {}); // Her harfte listeyi anlık filtrelemek için
      },
    ),
    
    const SizedBox(height: 5),

    
    // Malzeme listesinin bulunduğu sabit yükseklikli kutu (kaydırılabilir)
    Container(
      height: 150, 
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade400),
        borderRadius: BorderRadius.circular(8),
        
      ),
      child: ListView.builder(
        padding:  EdgeInsets.zero,
        // NOT: Burada filtre için malzemearama yerine arama (yemek adı kutusu)
        // kullanılmış; malzeme kutusuna yazılanla filtrelenmesi için
        // malzemearama.text olması gerekir.
        itemCount:malzemelerall.where((m) => m.toLowerCase().contains(arama.text.toLowerCase())).length,
        itemBuilder: (context, index) {
          // Filtrelenmiş malzemeler
         final filtrelenmisListe = malzemelerall
    .where((m) => m.toLowerCase().contains(malzemearama.text.toLowerCase()))
    .toList();
     final malzeme = filtrelenmisListe[index];
          // Bu malzeme daha önce seçilmiş mi?
          final zatenSeciliMi = _secilenMalzemeler.contains(malzeme);

          return ListTile(
            title: Text(malzeme),
            // Seçiliyse yeşil dolu kutu, değilse gri "ekle" ikonu
            trailing: Icon(
              zatenSeciliMi ? Icons.check_box : Icons.add_box_outlined,
              color: zatenSeciliMi ? Renkler.ana : Colors.grey,
            ),
            //tileColor: zatenSeciliMi ? const Color.fromARGB(255, 3, 76, 5) : Colors.white, Arkaplanı bozuyor çözemedim
            // Tıklayınca seçimi aç/kapat (toggle)
            onTap: () {
              setState(() {
                if (zatenSeciliMi) {
                  _secilenMalzemeler.remove(malzeme); // Seçimliyse çıkar
                } else {
                  _secilenMalzemeler.add(malzeme); // Seçili değilse ekle
                }
              });
            },
          );
        },
      ),
    ),

    const SizedBox(height: 10),

    // 4. Seçilenleri gösteren alan (İsteğe bağlı)
    Text("Seçilenler: ${_secilenMalzemeler.join(', ')}", style: const TextStyle(fontWeight: FontWeight.bold)),
  ],
),


              // ---------- Filtrelenmiş tarif listesi ----------
              // Expanded: kalan tüm alanı liste kaplasın diye
              Expanded(child: 
           ListView.builder(
            itemCount: tarifler.length,
            itemBuilder: (context,index){
              final yemek =tarifler[index];
              
              // Her tarif bir kart olarak gösterilir
              return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: const Icon(Icons.restaurant_menu, color: Renkler.ana),
        // Tarif adı
        title: Text(
          yemek.recipeName,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        // Tarifteki malzeme sayısı
        subtitle: Text(
          "Malzeme sayısı: ${yemek.ingredients.length}",
          style: const TextStyle(color: Colors.grey),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),

        onTap: () {
          widget.onSekmeDegistir(1,arananYemek: yemek.recipeName);
        },
      ),
    );
            },
            
          )
            )
            ]
            )
          );
        },
      ),
    );
  }
}