import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../auth_service.dart'; // YENİ: token ve API adresi için
import 'recipe.dart';


class ApiServisi {
  //tarif eklerken kullanıcı girişi var mı diye kontrol, eğer yoksa hata
  static Future<String?> tariflereEkle(String recipeName, String recipeVideoUrl,
      String recipetex, List<Ingredient> malzemeler) async {
    // Giriş yoksa isteği hiç göndermeden uyar
    if (!await AuthService.isLoggedIn()) {
      return 'Tarif eklemek için önce Hesap sekmesinden giriş yapın.';
    }
    try {
      //tarif veri yapısı
      final recipeData = Recipe(
        recipeId: 0, 
        recipeName: recipeName,
        recipeText: recipetex,
        ingredients: malzemeler,
      );

      // recipe ve gönderen bilgisini yollama
      final response = await http.post(
        Uri.parse('${AuthService.baseUrl}/api/Recipes'),
        headers: await AuthService.authHeaders(),
        body: jsonEncode({
          ...recipeData.toJson(),
          'recipe_video': recipeVideoUrl,
        }),
      );

      //hata kodu kontrolü? 200 ve 201 başarılı, 401 token hatalı, 404 normal hata vs vs
      if (response.statusCode == 200 || response.statusCode == 201) {
        return null; 
      }
      if (response.statusCode == 401) {
        // token geçersiz/süresi dolmuş: sil ve tekrar giriş iste
        await AuthService.logout();
        return 'Oturum süresi doldu, Hesap sekmesinden tekrar giriş yapın.';
      }
      return 'Tarif eklenemedi (${response.statusCode}): ${response.body}';
    } catch (e) {
      return 'Bağlantı hatası: $e';
    }
  }
}



class YemekEklePage extends StatefulWidget {
  const YemekEklePage({super.key});

  @override
  State<YemekEklePage> createState() => _YemekEPageState();
}

class _YemekEPageState extends State<YemekEklePage> {
  
  
final recipename_control = TextEditingController();
final recipevideo_control = TextEditingController();
final recipeing_control = TextEditingController();
final reciperecp_control = TextEditingController();
@override
void dispose(){
  recipename_control.dispose();
  recipevideo_control.dispose();
   recipeing_control.dispose();
   reciperecp_control.dispose();
  super.dispose();
}

  @override
  void initState() {
    super.initState();
     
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
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  
                  //Image.network("https://yemeksepeti.dhmedia.io/image/fd-tr/Products/24324517.jpg", width: 200), -->Foto eklenirse buradaydı
                  const SizedBox(height: 10),
                  Container(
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
                          child: Text("Tarif Giren Kisi", style: TextStyle(fontSize: 15, color: Colors.deepPurpleAccent)),
                        ),

Text("Yemek Adı:", style: const TextStyle(fontSize: 22, color: Colors.deepPurpleAccent, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  SizedBox(width: 150,child: 
                  TextField(controller: recipename_control,
                  maxLines: null,
      decoration: InputDecoration.collapsed(
        hintText: 'Yemek Adini girin',
        border: OutlineInputBorder(),
      ),
    ),),

    Text("Yemek Video:", style: const TextStyle(fontSize: 22, color: Colors.deepPurpleAccent, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  SizedBox(width: 150,child: 
                  TextField(controller: recipevideo_control,
                  maxLines: null,
      decoration: InputDecoration.collapsed(
        hintText: 'Yemek video linkini girin',
        border: OutlineInputBorder(),
      ),
    ),),

                        Text("Yemek icin gerekli malzemeler:", style: const TextStyle(fontSize: 18, color: Colors.deepPurpleAccent, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 5),
                        SizedBox(width: 150,child: 
                  TextField(controller: recipeing_control,
                  keyboardType: TextInputType.multiline,
                  maxLines: null,
      decoration: InputDecoration.collapsed(
        hintText: 'Yemek Malzemelerini giriniz',
        border: OutlineInputBorder(),
      ),
    ),),
                        
                        const SizedBox(height: 10),
                        Text("Yemegin Yapilisi:", style: const TextStyle(fontSize: 18, color: Colors.deepPurpleAccent, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 5),
                        SizedBox(width: 150,child: 
                  TextField(controller: reciperecp_control,
                  keyboardType: TextInputType.multiline,
                  maxLines: null,
      decoration: InputDecoration.collapsed(
        hintText: 'Yemek tarifini giriniz',
        border: OutlineInputBorder(),
      ),
    ),),
                       // YENİ: sonucu ekranın altında mesaj olarak gösterir,
                       // başarılıysa formu temizler.
                       TextButton(
                         onPressed: () async {
                           final hata = await ApiServisi.tariflereEkle(
                             recipename_control.text,
                             recipevideo_control.text,
                             reciperecp_control.text,
                             const [], // malzemeler şimdilik boş (ayrı bir iş)
                           );
                           if (!mounted) return;
                           ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                             content: Text(hata ??
                                 'Tarif gönderildi, admin onayından sonra yayınlanacak.'),
                           ));
                           if (hata == null) {
                             recipename_control.clear();
                             recipevideo_control.clear();
                             reciperecp_control.clear();
                           }
                         },
                         child: const Text("TarifEkle",
                             style: TextStyle(
                                 fontSize: 18,
                                 color: Colors.deepPurpleAccent,
                                 fontWeight: FontWeight.bold)),
                       ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
     
      );
     
  }
}