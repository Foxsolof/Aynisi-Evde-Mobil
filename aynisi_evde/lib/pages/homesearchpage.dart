import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'recipe.dart'; 


// 1. API Servisi (Fonksiyon adı ve veri tipi güncellendi)
class ApiServisi {
  //static const _adres = 'https://10.0.2.2:7100/api/Recipes'; //  'https://localhost:7100/api/Recipes';
  static String getadres(){
   if(kIsWeb){
    return 'https://localhost:7100/api/Recipes';
   }
   else if(Platform.isAndroid){
      return 'https://10.0.2.2:7100/api/Recipes';
   }
   else{
      return 'https://localhost:7100/api/Recipes';
   }
  }
  static Future<List<Recipe>> tarifleriGetir() async {
    
    final cevap = await http.get(Uri.parse(getadres()));
    if (cevap.statusCode != 200) {
      throw Exception('Sunucu hatası: ${cevap.statusCode}');
    }
    final List<dynamic> jsonListesi = jsonDecode(cevap.body);
    return jsonListesi
        .map((eleman) => Recipe.fromJson(eleman as Map<String, dynamic>))
        .toList();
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
   malzemearama.dispose(); //Malzeme listesi ici aramak icin

  super.dispose();
}
  @override
  void initState() {
    super.initState();
    futureTarifler = ApiServisi.tarifleriGetir(); 
    
  }

  
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Yemekler Sayfası (API)'),
        backgroundColor: Colors.green.shade400,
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

          final tariflerall = snapshot.data!; //Tüm hepsini tutan liste
          final List<Recipe> tarifler = arama.text.trim().isEmpty //arama metni boş mu değil mi
    ? tariflerall.where((t)=>_secilenMalzemeler.every((secilen)=>t.ingredients.any((ing)=>ing.name.toUpperCase()==secilen.toUpperCase()))).toList() 
    : tariflerall.where((t) => t.recipeName.toUpperCase().contains(arama.text.toUpperCase())).where((t)=>_secilenMalzemeler.every((secilen)=>t.ingredients.any((ing)=>ing.name.toUpperCase()==secilen.toUpperCase()))).toList(); // aradığın metni içeriyor mu
     //üsteki arama kısmı bossa alt kısım arama kısmında yazı varsa     
          
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(children: [
              
Row(mainAxisAlignment: MainAxisAlignment.center,children: [

SizedBox(width: 150,child: 
                  TextField(controller: arama, //Yemek sayfasından calinmis arama bari
                  maxLines: null,
                  onSubmitted: (value) {
                    setState(() {
                      
                    });
                  },
      decoration: InputDecoration.collapsed(
        hintText: 'Yemek Adini girin',
        border: OutlineInputBorder(),
      ),
    ),), 
    TextButton(onPressed:(){ setState(() {
      
    });}, child: Text("Ara", style: const TextStyle(fontSize: 18, color: Colors.deepPurpleAccent, fontWeight: FontWeight.bold))),
   

                  ],),


                 Column(
  children: [
    // Arama Çubuğu
    TextField(
      controller: malzemearama,
      decoration: const InputDecoration(
        hintText: 'Malzeme ara ve seç...',
        border: OutlineInputBorder(),
      ),
      onChanged: (deger) {
        setState(() {}); // Her harfte listeyi anlık filtrelemek için
      },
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
        padding:  EdgeInsets.zero,
        itemCount: _tumMalzemelerTest.where((m) => m.toLowerCase().contains(arama.text.toLowerCase())).length,
        itemBuilder: (context, index) {
          // Filtrelenmiş malzemeler
          final filtrelenmisListe = _tumMalzemelerTest.where((m) => m.toLowerCase().contains(arama.text.toLowerCase())).toList();
          final malzeme = filtrelenmisListe[index];
          final zatenSeciliMi = _secilenMalzemeler.contains(malzeme);

          return ListTile(
            title: Text(malzeme),
            trailing: Icon(
              zatenSeciliMi ? Icons.check_box : Icons.add_box_outlined,
              color: zatenSeciliMi ? Colors.green : Colors.grey,
            ),
            //tileColor: zatenSeciliMi ? const Color.fromARGB(255, 3, 76, 5) : Colors.white, Arkaplanı bozuyor çözemedim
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


              Expanded(child: 
           ListView.builder(
            itemCount: tarifler.length,
            itemBuilder: (context,index){
              final yemek =tarifler[index];
              
              return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: const Icon(Icons.restaurant_menu, color: Colors.deepPurple),
        title: Text(
          yemek.recipeName,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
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
      // floatingActionButton: FloatingActionButton(
      //   onPressed: () {
      //     widget.onSekmeDegistir(2);
      //   },
      //   child: const Text('Geri'),
      // ),
    );
  }
}