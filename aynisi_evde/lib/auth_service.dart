import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

// Giriş, kayıt ve çıkış işlemleri burada toplandı.
class AuthService {
  // API adresi (Chrome: localhost, Android emülatör: 10.0.2.2)
  static String get baseUrl {
    if (kIsWeb) return 'https://localhost:7100';
    if (Platform.isAndroid) return 'https://10.0.2.2:7100';
    return 'https://localhost:7100';
  }

  static const _storage = FlutterSecureStorage(); // token'ı güvenli saklar
  static const _jsonHeader = {'Content-Type': 'application/json; charset=UTF-8'};

  // Giriş yapar. Başarılıysa null, hata varsa hata mesajı döner.
  static Future<String?> login(String email, String password) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/api/Auth/login'),
        headers: _jsonHeader,
        body: jsonEncode({'email': email, 'password': password}),
      );
      return await _handleResponse(res);
    } catch (_) {
      return 'Sunucuya bağlanılamadı. API açık mı?';
    }
  }

  // Kayıt olur. Başarılıysa otomatik giriş de yapılmış olur (token döner).
  static Future<String?> register(
      String username, String email, String password) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/api/Auth/Register'),
        headers: _jsonHeader,
        body: jsonEncode(
            {'username': username, 'email': email, 'password': password}),
      );
      return await _handleResponse(res);
    } catch (_) {
      return 'Sunucuya bağlanılamadı. API açık mı?';
    }
  }

  // Giriş/kayıt yanıtını işler: başarılıysa token'ı kaydeder, değilse hata metni döner.
  static Future<String?> _handleResponse(http.Response res) async {
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      await _storage.write(key: 'jwt', value: data['token'] as String);
      await _storage.write(key: 'username', value: data['name'] as String);
      return null;
    }
    try {
      final d = jsonDecode(res.body);
      if (d is Map && d['message'] != null) return d['message'].toString();
    } catch (_) {}
    return 'Bir hata oluştu (${res.statusCode})';
  }

  // Oturum bilgileri
  static Future<void> logout() => _storage.deleteAll();
  static Future<String?> getToken() => _storage.read(key: 'jwt');
  static Future<String?> getUsername() => _storage.read(key: 'username');
  static Future<bool> isLoggedIn() async => (await getToken()) != null;

  // Giriş gerektiren isteklerde kullanılacak başlıklar (Bearer token dahil).
  static Future<Map<String, String>> authHeaders() async {
    final token = await getToken();
    return {
      ..._jsonHeader,
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }
}