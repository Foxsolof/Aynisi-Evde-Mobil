import 'package:flutter/material.dart';
import '../auth_service.dart';

// Hesap sekmesi: giriş yapılmamışsa giriş/kayıt formu, yapılmışsa karşılama gösterir.
class HesapPage extends StatefulWidget {
  const HesapPage({super.key});

  @override
  State<HesapPage> createState() => _HesapPageState();
}

class _HesapPageState extends State<HesapPage> {
  final _userCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  String? _username;          // null = giriş yok
  bool _loading = true;       // ilk açılışta oturum kontrol ediliyor
  bool _busy = false;         // istek sürerken butonu kilitler
  bool _registerMode = false; // false: giriş formu, true: kayıt formu
  String? _error;             // formun altındaki kırmızı hata mesajı

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  @override
  void dispose() {
    _userCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  // Kayıtlı oturum var mı bakar, ekranı ona göre günceller.
  Future<void> _loadState() async {
    final logged = await AuthService.isLoggedIn();
    final name = await AuthService.getUsername();
    if (!mounted) return;
    setState(() {
      _username = logged ? (name ?? '') : null;
      _loading = false;
    });
  }

  // Giriş/Kayıt butonu: moda göre ilgili isteği gönderir.
  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = _registerMode
        ? await AuthService.register(
            _userCtrl.text.trim(), _emailCtrl.text.trim(), _passCtrl.text)
        : await AuthService.login(_emailCtrl.text.trim(), _passCtrl.text);
    if (!mounted) return;
    if (err == null) {
      _passCtrl.clear();
      await _loadState();
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (!mounted) return;
    setState(() => _username = null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hesap'),
        backgroundColor: Colors.green.shade400,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400), // geniş ekranda form yayılmasın
                  child: _username != null ? _loggedInView() : _formView(),
                ),
              ),
            ),
    );
  }

  // Giriş yapılmışsa görünen kısım
  Widget _loggedInView() => Column(
        children: [
          const Icon(Icons.account_circle, size: 80, color: Colors.green),
          const SizedBox(height: 12),
          Text('Merhaba, $_username',
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          ElevatedButton(onPressed: _logout, child: const Text('Çıkış Yap')),
        ],
      );

  // Giriş yapılmamışsa görünen form (giriş ve kayıt aynı formu kullanır)
  Widget _formView() => Column(
        children: [
          Text(_registerMode ? 'Kayıt Ol' : 'Giriş Yap',
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          if (_registerMode) ...[ // kullanıcı adı sadece kayıtta gerekli
            TextField(
              controller: _userCtrl,
              decoration: const InputDecoration(
                  labelText: 'Kullanıcı adı', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
                labelText: 'E-posta', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passCtrl,
            obscureText: true, // şifreyi gizle
            decoration: const InputDecoration(
                labelText: 'Şifre', border: OutlineInputBorder()),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _busy ? null : _submit, // istek sürerken pasif
            child: _busy
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : Text(_registerMode ? 'Kayıt Ol' : 'Giriş'),
          ),
          // Giriş <-> kayıt geçişi
          TextButton(
            onPressed: () => setState(() {
              _registerMode = !_registerMode;
              _error = null;
            }),
            child: Text(_registerMode
                ? 'Zaten hesabın var mı? Giriş yap'
                : 'Hesabın yok mu? Kayıt ol'),
          ),
        ],
      );
}