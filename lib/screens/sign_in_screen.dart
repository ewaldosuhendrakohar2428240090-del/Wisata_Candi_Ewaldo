import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:wisata_candi/screens/sign_up_screen.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen>
    with SingleTickerProviderStateMixin {
  // 1. Deklarasikan controller dan variabel
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  String _errorText = '';
  bool _obscurePassword = true;

  late AnimationController _entranceController;
  late Animation<double> _fadeIn;
  late Animation<Offset> _slideIn;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    )..forward();

    _fadeIn = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );
    _slideIn = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _entranceController, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<Map<String, String>> _retrieveAndDecryptDataFromPrefs(
    SharedPreferences sharedPreferences,
  ) async {
    final encryptedUsername = sharedPreferences.getString('username');
    final encryptedPassword = sharedPreferences.getString('password');
    final keyString = sharedPreferences.getString('key');
    final ivString = sharedPreferences.getString('iv');

    if (encryptedUsername == null ||
        encryptedPassword == null ||
        encryptedUsername.isEmpty ||
        encryptedPassword.isEmpty) {
      return {};
    }

    if (keyString != null && ivString != null && keyString.isNotEmpty && ivString.isNotEmpty) {
      try {
        final encrypt.Key key = encrypt.Key.fromBase64(keyString);
        final encrypt.IV iv = encrypt.IV.fromBase64(ivString);
        final encrypter = encrypt.Encrypter(encrypt.AES(key));
        final decryptedUsername = encrypter.decrypt64(encryptedUsername, iv: iv);
        final decryptedPassword = encrypter.decrypt64(encryptedPassword, iv: iv);
        return {'username': decryptedUsername, 'password': decryptedPassword};
      } catch (_) {
        // Fallback jika dekripsi gagal
      }
    }

    // Fallback dekripsi fixed key atau plaintext
    try {
      final fixedKey = encrypt.Key.fromLength(32);
      final fixedIv = encrypt.IV.fromLength(16);
      final encrypter = encrypt.Encrypter(encrypt.AES(fixedKey));
      final decryptedUsername = encrypter.decrypt64(encryptedUsername, iv: fixedIv);
      final decryptedPassword = encrypter.decrypt64(encryptedPassword, iv: fixedIv);
      return {'username': decryptedUsername, 'password': decryptedPassword};
    } catch (_) {
      return {'username': encryptedUsername, 'password': encryptedPassword};
    }
  }

  Future<void> _signIn() async {
    final String enteredUsername = _usernameController.text.trim();
    final String enteredPassword = _passwordController.text.trim();

    if (enteredUsername.isEmpty || enteredPassword.isEmpty) {
      setState(() {
        _errorText = 'Nama pengguna dan kata sandi tidak boleh kosong';
      });
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final data = await _retrieveAndDecryptDataFromPrefs(prefs);

    if (data.isEmpty) {
      setState(() {
        _errorText = 'Akun tidak ditemukan. Silakan Sign Up terlebih dahulu.';
      });
      return;
    }

    final decryptedUsername = data['username'];
    final decryptedPassword = data['password'];

    if (enteredUsername == decryptedUsername && enteredPassword == decryptedPassword) {
      await prefs.setBool('isSignedIn', true);
      await prefs.setBool('isSignIn', true); // kompatibilitas kedua key
      setState(() {
        _errorText = '';
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign In berhasil!')),
        );
        Navigator.pop(context);
      }
    } else {
      setState(() {
        _errorText = 'Nama pengguna atau kata sandi tidak sesuai';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sign In'),
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: FadeTransition(
              opacity: _fadeIn,
              child: SlideTransition(
                position: _slideIn,
                child: Form(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      TextFormField(
                        controller: _usernameController,
                        decoration: const InputDecoration(
                          labelText: 'Nama Pengguna',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _passwordController,
                        decoration: InputDecoration(
                          labelText: 'Kata Sandi',
                          errorText: _errorText.isNotEmpty ? _errorText : null,
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                          ),
                        ),
                        obscureText: _obscurePassword,
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: _signIn,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 48),
                        ),
                        child: const Text('Sign In'),
                      ),
                      const SizedBox(height: 10),
                      RichText(
                        text: TextSpan(
                          text: 'Belum punya akun? ',
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.deepPurple,
                          ),
                          children: [
                            TextSpan(
                              text: 'Daftar di sini.',
                              style: const TextStyle(
                                color: Colors.blue,
                                decoration: TextDecoration.underline,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                              recognizer: TapGestureRecognizer()
                                ..onTap = () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const SignUpScreen(),
                                    ),
                                  );
                                },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
