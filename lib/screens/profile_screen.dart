import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:wisata_candi/data/candi_data.dart';
import 'package:wisata_candi/screens/sign_in_screen.dart';
import 'package:wisata_candi/widgets/profile_info_item.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  bool isSignedIn = false;
  String fullName = '';
  String userName = '';
  int favoriteCandiCount = 0;
  String? profileImageBase64;
  String? profileImagePath;

  late AnimationController _fadeAnimationController;
  late Animation<double> _fadeAnimation;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _fadeAnimationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    )..forward();

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeAnimationController, curve: Curves.easeIn),
    );

    _loadProfileData();
  }

  @override
  void dispose() {
    _fadeAnimationController.dispose();
    super.dispose();
  }

  Future<void> _loadProfileData() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    final bool signed = prefs.getBool('isSignedIn') ??
        prefs.getBool('isSignIn') ??
        false;

    // Hitung jumlah favorit
    final favoriteNames = prefs.getStringList('favoriteCandiNames') ?? [];
    int favCount = favoriteNames.length;
    if (favCount == 0) {
      for (var candi in candiList) {
        if (prefs.getBool('favorite_${candi.name}') ?? false) {
          favCount++;
        }
      }
    }

    // Identitas terenkripsi
    final encryptedFullName = prefs.getString('fullname');
    final encryptedUserName = prefs.getString('username');
    final keyString = prefs.getString('key');
    final ivString = prefs.getString('iv');

    String decName = '';
    String decUser = '';

    if (encryptedFullName != null &&
        encryptedUserName != null &&
        encryptedFullName.isNotEmpty &&
        encryptedUserName.isNotEmpty) {
      if (keyString != null &&
          ivString != null &&
          keyString.isNotEmpty &&
          ivString.isNotEmpty) {
        try {
          final key = encrypt.Key.fromBase64(keyString);
          final iv = encrypt.IV.fromBase64(ivString);
          final encrypter = encrypt.Encrypter(encrypt.AES(key));
          decName = encrypter.decrypt64(encryptedFullName, iv: iv);
          decUser = encrypter.decrypt64(encryptedUserName, iv: iv);
        } catch (_) {}
      }

      if (decName.isEmpty && decUser.isEmpty) {
        try {
          final fixedKey = encrypt.Key.fromLength(32);
          final fixedIv = encrypt.IV.fromLength(16);
          final encrypter = encrypt.Encrypter(encrypt.AES(fixedKey));
          decName = encrypter.decrypt64(encryptedFullName, iv: fixedIv);
          decUser = encrypter.decrypt64(encryptedUserName, iv: fixedIv);
        } catch (_) {
          decName = encryptedFullName;
          decUser = encryptedUserName;
        }
      }
    }

    final imgBase64 = prefs.getString('profileImageBase64');
    final imgPath = prefs.getString('profile_image_path');

    setState(() {
      isSignedIn = signed;
      favoriteCandiCount = favCount;
      fullName = decName;
      userName = decUser;
      profileImageBase64 = imgBase64;
      profileImagePath = imgPath;
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(source: source);
      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        final base64String = base64Encode(bytes);

        final SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setString('profileImageBase64', base64String);
        await prefs.setString('profile_image_path', pickedFile.path);

        setState(() {
          profileImageBase64 = base64String;
          profileImagePath = pickedFile.path;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Foto profil berhasil diperbarui')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _showImagePickerModal() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(
                title: Text(
                  'Pilih Foto Profil',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Galeri'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Kamera'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _signOut() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isSignedIn', false);
    await prefs.setBool('isSignIn', false);

    setState(() {
      isSignedIn = false;
      userName = '';
      fullName = '';
      favoriteCandiCount = 0;
      profileImageBase64 = null;
      profileImagePath = null;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Anda berhasil Sign Out')),
      );
    }
  }

  ImageProvider? _getProfileImage() {
    if (profileImageBase64 != null && profileImageBase64!.isNotEmpty) {
      try {
        return MemoryImage(base64Decode(profileImageBase64!));
      } catch (_) {}
    }
    if (profileImagePath != null && File(profileImagePath!).existsSync()) {
      return FileImage(File(profileImagePath!));
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Stack(
          children: [
            Container(
              height: 200,
              width: double.infinity,
              color: Colors.deepPurple,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // Profile Header & Avatar
                    Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 150),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Colors.deepPurple,
                                  width: 2,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: CircleAvatar(
                                radius: 50,
                                backgroundColor: Colors.deepPurple[100],
                                backgroundImage: _getProfileImage(),
                                child: _getProfileImage() == null
                                    ? const Icon(
                                        Icons.person,
                                        size: 60,
                                        color: Colors.deepPurple,
                                      )
                                    : null,
                              ),
                            ),
                            if (isSignedIn)
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: GestureDetector(
                                  onTap: _showImagePickerModal,
                                  child: Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.deepPurple,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2.5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.3,
                                          ),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        Icons.camera_alt,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Divider(color: Colors.deepPurple[100]),
                    const SizedBox(height: 4),

                    // Baris Pengguna
                    ProfileInfoItem(
                      icon: Icons.lock,
                      label: 'Pengguna',
                      value: isSignedIn && userName.isNotEmpty ? userName : '-',
                      iconColor: Colors.amber,
                    ),
                    const SizedBox(height: 4),
                    Divider(color: Colors.deepPurple[100]),
                    const SizedBox(height: 4),

                    // Baris Nama
                    ProfileInfoItem(
                      icon: Icons.person,
                      label: 'Nama',
                      value: isSignedIn && fullName.isNotEmpty ? fullName : '-',
                      iconColor: Colors.blue,
                      showEditIcon: isSignedIn,
                      onEditPressed: () {},
                    ),
                    const SizedBox(height: 4),
                    Divider(color: Colors.deepPurple[100]),
                    const SizedBox(height: 4),

                    // Baris Favorit
                    ProfileInfoItem(
                      icon: Icons.favorite,
                      label: 'Favorit',
                      value: isSignedIn ? '$favoriteCandiCount' : '0',
                      iconColor: Colors.red,
                    ),
                    const SizedBox(height: 4),
                    Divider(color: Colors.deepPurple[100]),
                    const SizedBox(height: 24),

                    // Action Button (Sign In / Sign Out)
                    isSignedIn
                        ? ElevatedButton(
                            onPressed: _signOut,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurple,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(160, 44),
                            ),
                            child: const Text('Sign Out'),
                          )
                        : ElevatedButton(
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const SignInScreen(),
                                ),
                              );
                              _loadProfileData();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurple,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(160, 44),
                            ),
                            child: const Text('Sign In'),
                          ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
