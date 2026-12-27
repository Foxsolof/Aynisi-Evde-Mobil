import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../auth_service.dart';

class ApprovalPage extends StatefulWidget {
  const ApprovalPage({super.key});

  @override
  State<ApprovalPage> createState() => _ApprovalPageState();
}

class _ApprovalPageState extends State<ApprovalPage> {
  List<dynamic> tarifler = [];
  bool yukleniyor = true;
  String? hataMesaji;
  String filtre = 'tumu'; // 'tumu', 'bekleyen', 'onayli'

  @override
  void initState() {
    super.initState();
    _tarifleriYukle();
  }

  Future<void> _tarifleriYukle() async {
    setState(() {
      yukleniyor = true;
      hataMesaji = null;
    });

    if (!await AuthService.isLoggedIn()) {
      if (!mounted) return;
      setState(() {
        hataMesaji = 'Bu sayfayı görmek için admin hesabıyla giriş yapmalısınız.';
        yukleniyor = false;
      });
      return;
    }

    try {
      final response = await http.get(
        Uri.parse('${AuthService.baseUrl}/api/Recipes/all'),
        headers: await AuthService.authHeaders(),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          tarifler = data.cast<Map<String, dynamic>>();

          yukleniyor = false;
        });
      } else if (response.statusCode == 401) {
        await AuthService.logout();
        setState(() {
          hataMesaji = 'Oturum süresi doldu, lütfen tekrar giriş yapın.';
          yukleniyor = false;
        });
      } else if (response.statusCode == 403) {
        setState(() {
          hataMesaji = 'Bu sayfaya yalnızca adminler erişebilir.';
          yukleniyor = false;
        });
      } else {
        setState(() {
          hataMesaji = 'Sunucu hatası (${response.statusCode}): ${response.body}';
          yukleniyor = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        hataMesaji = 'Bağlantı hatası: $e';
        yukleniyor = false;
      });
    }
  }

  Future<void> _onayDurumuDegistir(int recipeId, bool onayliMi) async {
    try {
      final response = await http.put(
        Uri.parse('${AuthService.baseUrl}/api/Recipes/$recipeId/approval'),
        headers: await AuthService.authHeaders(),
        body: jsonEncode(onayliMi),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          final index = tarifler.indexWhere((t) => t['recipe_id'] == recipeId);
          if (index != -1) {
            tarifler[index]['approval'] = onayliMi;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              onayliMi ? 'Tarif onaylandı.' : 'Tarifin onayı kaldırıldı.',
            ),
            backgroundColor: onayliMi ? Colors.green : Colors.orange,
          ),
        );
      } else if (response.statusCode == 401) {
        await AuthService.logout();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Oturum süresi doldu, lütfen tekrar giriş yapın.'),
          ),
        );
      } else if (response.statusCode == 403) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bu işlem için admin yetkisi gerekir.'),
            backgroundColor: Colors.red,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('İşlem başarısız (${response.statusCode}): ${response.body}'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Bağlantı hatası: $e')),
      );
    }
  }

  List<dynamic> get _filtrelenmisTarifler {
    if (filtre == 'bekleyen') {
      return tarifler.where((t) => t['approval'] != true).toList();
    }
    if (filtre == 'onayli') {
      return tarifler.where((t) => t['approval'] == true).toList();
    }
    return tarifler;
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

  @override
  Widget build(BuildContext context) {
    final gosterilecekListe = _filtrelenmisTarifler;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tarif Onay Paneli'),
        backgroundColor: Colors.green.shade400,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Yenile',
            onPressed: _tarifleriYukle,
          ),
        ],
      ),
      body: yukleniyor
          ? const Center(child: CircularProgressIndicator())
          : hataMesaji != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.lock_outline, size: 56, color: Colors.red),
                        const SizedBox(height: 12),
                        Text(
                          hataMesaji!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.red, fontSize: 16),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _tarifleriYukle,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Tekrar Dene'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: Text('Tümü (${tarifler.length})'),
                            selected: filtre == 'tumu',
                            onSelected: (_) => setState(() => filtre = 'tumu'),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: Text(
                              'Bekleyen (${tarifler.where((t) => t['approval'] != true).length})',
                            ),
                            selected: filtre == 'bekleyen',
                            onSelected: (_) => setState(() => filtre = 'bekleyen'),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: Text(
                              'Onaylı (${tarifler.where((t) => t['approval'] == true).length})',
                            ),
                            selected: filtre == 'onayli',
                            onSelected: (_) => setState(() => filtre = 'onayli'),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: gosterilecekListe.isEmpty
                          ? const Center(child: Text('Bu filtrede tarif bulunamadı.'))
                          : RefreshIndicator(
                              onRefresh: _tarifleriYukle,
                              child: ListView.builder(
                                padding: const EdgeInsets.all(12),
                                itemCount: gosterilecekListe.length,
                                itemBuilder: (context, index) {
                                  final tarif = gosterilecekListe[index];
                                  final bool onayli = tarif['approval'] == true;
                                  final int recipeId = tarif['recipe_id'] as int;
                                  final List<dynamic> malzemeler =
                                      tarif['ingredients'] as List<dynamic>? ?? [];
                                  final String videoUrl =
                                      tarif['recipe_video']?.toString() ?? '';

                                  return Card(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    elevation: 2,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  tarif['recipe_name']?.toString() ??
                                                      'İsimsiz Tarif',
                                                  style: const TextStyle(
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.deepPurpleAccent,
                                                  ),
                                                ),
                                              ),
                                              Chip(
                                                label: Text(
                                                  onayli ? 'Onaylı' : 'Bekliyor',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                                backgroundColor: onayli
                                                    ? Colors.green
                                                    : Colors.orange,
                                              ),
                                            ],
                                          ),
                                          if (malzemeler.isNotEmpty) ...[
                                            const SizedBox(height: 6),
                                            const Text(
                                              'Malzemeler:',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                              ),
                                            ),
                                            Text(
                                              malzemeler
                                                  .map((m) =>
                                                      "${m['amount']} ${m['unit']} ${m['name']}")
                                                  .join(', '),
                                              style: const TextStyle(fontSize: 13),
                                            ),
                                          ],
                                          const SizedBox(height: 8),
                                          Text(
                                            tarif['recipe']?.toString() ?? '',
                                            maxLines: 4,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 14),
                                          ),
                                          if (videoUrl.isNotEmpty) ...[
                                              const SizedBox(height: 8),
                                              ClipRRect(
                                                borderRadius: BorderRadius.circular(8),
                                                child: Container(
                                                  width: double.infinity,
                                                  height: 160,
                                                  color: Colors.transparent,
                                                  child: Image.network(
                                                    fotourl(videoUrl),
                                                    fit: BoxFit.contain, 
                                                  ),
                                                ),
                                              ),
                                            ],
                                          const SizedBox(height: 12),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.end,
                                            children: [
                                              if (!onayli)
                                                ElevatedButton.icon(
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: Colors.green,
                                                    foregroundColor: Colors.white,
                                                  ),
                                                  icon: const Icon(Icons.check),
                                                  label: const Text('Onayla'),
                                                  onPressed: () =>
                                                      _onayDurumuDegistir(
                                                          recipeId, true),
                                                )
                                              else
                                                ElevatedButton.icon(
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: Colors.red,
                                                    foregroundColor: Colors.white,
                                                  ),
                                                  icon: const Icon(Icons.close),
                                                  label:
                                                      const Text('Onayı Kaldır'),
                                                  onPressed: () =>
                                                      _onayDurumuDegistir(
                                                          recipeId, false),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                    ),
                  ],
                ),
    );
  }
}