import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'tema.dart';
import 'package:http/http.dart' as http;
import 'pages/yemek_page.dart';
import 'pages/homesearchpage.dart';
import 'pages/addrec.dart';
import 'pages/hesap_page.dart';
import 'pages/dolabim_page.dart';
import 'pages/recipe.dart';
import 'pages/favorites.dart';
import 'pages/approval_page.dart';
import 'auth_service.dart';

// Geliştirme için: kendi imzalı (localhost) HTTPS sertifikasını kabul eder.
class DevHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (X509Certificate cert, String host, int port) => true;
  }
}
void main() { HttpOverrides.global = DevHttpOverrides();runApp(const MyApp());}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'AynısıEvde',
        theme: uygulamaTemasi,
        home: const AnaSayfa(),
      );
}

class AnaSayfa extends StatefulWidget {
  const AnaSayfa({super.key});

 State<AnaSayfa> createState() => _AnaSayfaState();
}

class _AnaSayfaState extends State<AnaSayfa> {
  String? secilenArananYemekAdi;
  int seciliSekme = 0;
bool adminMi = false;

@override
void initState() {
  super.initState();
  AuthService.girisDurumu.addListener(_adminKontrolEt);
    _adminKontrolEt();
  
}

@override
  void dispose() {
    AuthService.girisDurumu.removeListener(_adminKontrolEt);
    super.dispose();
  }

  Future<void> _adminKontrolEt() async {
    final girisli = await AuthService.isLoggedIn();
    final admin = girisli && await AuthService.isAdmin();
    if (!mounted) return;
    setState(() {
      adminMi = admin;
      // Eğer adminlikten çıkıldıysa ve kullanıcı Onay sekmesindeyse (index 7) Ana Sayfa'ya dön
      if (!adminMi && seciliSekme >= 7) {
        seciliSekme = 0;
      }
    });
  }

  // Sekmelerin içerikleri. Sıra, alttaki menü butonlarının sırasıyla aynı olmalı.
  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: seciliSekme,
      children:  [
        Anasayfa_content(),
        YemekPage(Ilkyemek:secilenArananYemekAdi
        ,onSekmeDegistir: (yeniIndex,{String? arananYemek}){setState(() {
          seciliSekme=yeniIndex;
          if (arananYemek != null) {
                  secilenArananYemekAdi = arananYemek;
          }
        });
        },),
        YemekEklePage(),
        Homesearch(Ilkyemek:secilenArananYemekAdi
        ,onSekmeDegistir: (yeniIndex,{String? arananYemek}){setState(() {
          seciliSekme=yeniIndex;
          if (arananYemek != null) {
                  secilenArananYemekAdi = arananYemek;
          }
        });
        },),
        HesapPage(),
        DolabimPage(),
        FavoriPage(),
        if(adminMi)ApprovalPage(), // YENİ: eski SizedBox.shrink() yerine
      ],
    ),

    // Alt menü
    bottomNavigationBar: NavigationBar(
      selectedIndex: seciliSekme,
      onDestinationSelected: (i) => setState(() => seciliSekme = i),
      labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
      backgroundColor: Colors.white,
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Ana Sayfa',
        ),
        const NavigationDestination(
          icon: Icon(Icons.restaurant_menu_outlined),
          selectedIcon: Icon(Icons.restaurant_menu),
          label: 'Yemek',
        ),
        const NavigationDestination(
          icon: Icon(Icons.add_circle_outline),
          selectedIcon: Icon(Icons.add_circle),
          label: 'Ekle',
        ),
        const NavigationDestination(
          icon: Icon(Icons.search),
          selectedIcon: Icon(Icons.search),
          label: 'Ara',
        ),
        const NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Hesap',
        ),
        const NavigationDestination(
          icon: Icon(Icons.kitchen_outlined),
          selectedIcon: Icon(Icons.kitchen),
          label: 'Dolabım',
        ),
        const NavigationDestination(
          icon: Icon(Icons.star_border),
          selectedIcon: Icon(Icons.star),
          label: 'Favori',
        ),
        if (adminMi)
        const NavigationDestination(
          icon: Icon(Icons.verified_outlined),
          selectedIcon: Icon(Icons.verified),
          label: 'Onay',
        ),
      ],
    ),
  );
}

class ApiServisi {
  //static const _adres = 'https://10.0.2.2:7100/api/Recipes'; //  'https://localhost:7100/api/Recipes';
  static String getadres(){
   if(kIsWeb){
    return 'https://localhost:7100/api/Recipes';
   }
   else if(Platform.isAndroid){
      return 'https://localhost:7100/api/Recipes'; //'https://10.0.2.2:7100/api/Recipes';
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
class Anasayfa_content extends StatefulWidget {
  
const Anasayfa_content({super.key});
  @override
  State<Anasayfa_content> createState() => _Anasayfa_content();
}

class _Anasayfa_content extends State<Anasayfa_content> {
 
late Future<List<Recipe>> futureTarifler;

final random = Random();
int? sayi1;
  int? sayi2;
  int? sayi3;
  int? sayi4;
@override
void initState() {
  super.initState();
  futureTarifler = ApiServisi.tarifleriGetir();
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


Widget _yemekKarti(Recipe yemek) {
  return Expanded(
    child: Card(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Image.network(fotourl(yemek.recipe_video), fit: BoxFit.cover),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: SizedBox(
              height: 40,
              child: Center(
                child: Text(
                  yemek.recipeName,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Renkler.yazi,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}



void rastgeleSec(int uzunluk) {
    sayi1 = random.nextInt(uzunluk);
    sayi2 = random.nextInt(uzunluk);
    sayi3 = random.nextInt(uzunluk);
    sayi4 = random.nextInt(uzunluk);

    if (uzunluk >= 4) {
      while (sayi2 == sayi1) {
        sayi2 = random.nextInt(uzunluk);
      }
      while (sayi3 == sayi1 || sayi3==sayi2) {
        sayi3 = random.nextInt(uzunluk);
      }
      while (sayi4 == sayi1 || sayi4==sayi2 ||sayi4==sayi3) {
        sayi4 = random.nextInt(uzunluk);
      }
    }
}

@override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AynısıEvde'),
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
final random = Random();
          final tarifler = snapshot.data!;
          

if (sayi1 == null || sayi2 == null || sayi3==null ||sayi4==null) {
  rastgeleSec(tarifler.length);
}

var yemek1 = tarifler[sayi1!];
var yemek2 = tarifler[sayi2!];
var yemek3 = tarifler[sayi3!];
var yemek4 = tarifler[sayi4!];


          return Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                              Text("Günün Önerisi", style: const TextStyle(fontSize: 24, color: Renkler.yazi, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
  ConstrainedBox(
  constraints: const BoxConstraints(maxWidth: 600), 
  child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _yemekKarti(yemek1),
            const SizedBox(width: 12),
            _yemekKarti(yemek2),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _yemekKarti(yemek3),
            const SizedBox(width: 12),
            _yemekKarti(yemek4),
          ],
        ),
      ],
    ),
  ),
),
                Row(mainAxisAlignment: MainAxisAlignment.center,children: [


    TextButton(onPressed:(){ setState(() {
      rastgeleSec(tarifler.length);
      
    });}, child: Text("Yenile", style: const TextStyle(fontSize: 18, color: Renkler.ana, fontWeight: FontWeight.bold))),
   

                  ],)
                ],
              ),
            ),
          );
        },
        
      ),
      
    );
  }
}