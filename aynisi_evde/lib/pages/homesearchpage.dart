import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'recipe.dart'; // Recipe modeli (recipeName, ingredients, fromJson vb.)
import '../auth_service.dart';


// ============================================================
// 1. API SERVİSİ
// Backend'den (ASP.NET API) tarif listesini çeken yardımcı sınıf.
// ============================================================
class ApiServisi {
  //static const _adres = 'https://10.0.2.2:7100/api/Recipes'; //  'https://localhost:7100/api/Recipes';

  // Çalışılan platforma göre doğru API adresini döndürür.
  static String getadres(){
   if(kIsWeb){
    // Web'de tarayıcı doğrudan localhost'a erişebilir.
    return 'https://localhost:7100/api';
   }
   else if(Platform.isAndroid){
      // Android emülatöründe 10.0.2.2, bilgisayarın localhost'unu temsil eder.
      return 'https://localhost:7100/api';
   }
   else{
      // Diğer platformlar (Windows, iOS simülatör, macOS vb.)
      return 'https://localhost:7100/api';
   }
  }

  // API'ye GET isteği atar, gelen JSON listesini Recipe nesnelerine çevirir.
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


// ============================================================
// 2. ANA SAYFA WIDGET'I
// Tarifleri listeler; isme ve seçilen malzemelere göre filtreler.
// ============================================================
class Homesearch extends StatefulWidget {
  // Üst widget'taki sekmeyi değiştirmek için callback.
  // Bir tarife tıklanınca 1. sekmeye geçilir ve yemek adı gönderilir.
  final Function (int index, {String? arananYemek}) onSekmeDegistir;
  // Dışarıdan gelen ilk arama metni (başka sekmeden yönlendirme için)
  final String? Ilkyemek;
  const Homesearch({super.key,this.Ilkyemek,required this.onSekmeDegistir});

  @override
  State<Homesearch> createState() => _YemekPageState();
}

class _YemekPageState extends State<Homesearch> {
  
  // API'den gelecek tarif listesini bekleyen Future (FutureBuilder'da kullanılır)
  late Future<List<Recipe>> futureTarifler;
late Future<dynamic> futureTumMalzemeler;
// Yemek adı arama kutusunun kontrolcüsü
final arama = TextEditingController();
// Malzeme arama kutusunun kontrolcüsü
final malzemearama = TextEditingController();
String _aramaMetni="";

// Üst widget'tan gelen Ilkyemek değeri değişirse arama kutusunu günceller.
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
// Kullanıcının seçtiği malzemeler (Set: aynı malzeme iki kez eklenemez)
final Set<String> _secilenMalzemeler = {};
// Malzeme listesi (şimdilik test verisi, API'den gelince değişecek)
final List<String> _tumMalzemelerTest = ['Meybuz', 'Kıyma', 'Hamur','Domates','Sucuk','Seker']; // gecici olarak api gelene kadar test amacli ekledim


// Sayfa kapanırken kontrolcüleri temizler (bellek sızıntısını önler)
@override
void dispose(){
  arama.dispose();
   malzemearama.dispose(); //Malzeme listesi ici aramak icin
AuthService.tarifGuncelleme.removeListener(_tarifleriYenile);
  super.dispose();
}

  // Sayfa ilk açıldığında tarifleri API'den çekmeye başlar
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
        title: const Text('Yemekler Sayfası (API)'),
        backgroundColor: Colors.green.shade400,
      ),
      
      // FutureBuilder: API cevabının durumuna göre ekranı çizer
      body:FutureBuilder<List<dynamic>>(
            future: Future.wait([futureTarifler, futureTumMalzemeler]),
        builder: (context, snapshot) {
          
          // Durum 1: Veri hâlâ yükleniyor -> dönen çember göster
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } 
          
          // Durum 2: Hata oluştu -> hata mesajını göster
          else if (snapshot.hasError) {
            return Center(child: Text("Hata Oluştu: ${snapshot.error}\n(Lütfen API'nin açık olduğundan emin olun)"));
          } 
          
          // Durum 3: Veri geldi ama liste boş
          else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("Hiç yemek tarifi bulunamadı."));
          }

          // Durum 4: Veri başarıyla geldi
          final tariflerxo = snapshot.data!; //Tüm hepsini tutan liste
          final List<Recipe> tariflerall =tariflerxo[0];
          final malzemelerall= tariflerxo[1] as List<dynamic>;
          // Filtreleme mantığı:
          // - Yemek adı kutusu boşsa: sadece seçilen malzemelere göre filtrele
          // - Doluysa: hem yemek adına (büyük/küçük harf duyarsız) hem malzemelere göre filtrele
          // "every" ile seçilen TÜM malzemeler tarifte bulunmak zorunda.
          final List<Recipe> tarifler = arama.text.trim().isEmpty //arama metni boş mu değil mi
    ? tariflerall.where((t)=>_secilenMalzemeler.every((secilen)=>t.ingredients.any((ing)=>ing.name.toUpperCase()==secilen.toUpperCase()))).toList() 
    : tariflerall.where((t) => t.recipeName.toUpperCase().contains(arama.text.toUpperCase())).where((t)=>_secilenMalzemeler.every((secilen)=>t.ingredients.any((ing)=>ing.name.toUpperCase()==secilen.toUpperCase()))).toList(); // aradığın metni içeriyor mu
     //üsteki arama kısmı bossa alt kısım arama kısmında yazı varsa     
          
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(children: [
              
// ---------- Yemek adı arama satırı ----------
Row(mainAxisAlignment: MainAxisAlignment.center,children: [

SizedBox(width: 150,child: 
                  TextField(controller: arama, //Yemek sayfasından calinmis arama bari
                  maxLines: null,
                  // Enter'a basılınca ekranı yeniden çizip filtreyi uygular
                  onSubmitted: (value) {
                    setState(() {
                      
                    });
                  },
      decoration: InputDecoration.collapsed(
        hintText: 'Yemek Adini girin',
        border: OutlineInputBorder(),
      ),
    ),), 
    // "Ara" butonu: ekranı yenileyerek filtreyi uygular
    TextButton(onPressed:(){ setState(() {
      
    });}, child: Text("Ara", style: const TextStyle(fontSize: 18, color: Colors.deepPurpleAccent, fontWeight: FontWeight.bold))),
   

                  ],),


                 // ---------- Malzeme seçme bölümü ----------
                 Column(
  children: [
    // Malzeme arama çubuğu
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
              color: zatenSeciliMi ? Colors.green : Colors.grey,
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
        leading: const Icon(Icons.restaurant_menu, color: Colors.deepPurple),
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
        // Karta tıklanınca 1. sekmeye geç ve seçilen yemeğin adını gönder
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