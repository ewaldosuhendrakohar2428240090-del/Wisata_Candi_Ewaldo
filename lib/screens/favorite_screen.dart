import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wisata_candi/data/candi_data.dart';
import 'package:wisata_candi/models/candi.dart';
import 'package:wisata_candi/screens/detail_screen.dart';
import 'package:wisata_candi/screens/sign_in_screen.dart';

class FavoriteScreen extends StatefulWidget {
  const FavoriteScreen({super.key});

  @override
  State<FavoriteScreen> createState() => _FavoriteScreenState();
}

class _FavoriteScreenState extends State<FavoriteScreen>
    with SingleTickerProviderStateMixin {
  List<Candi> _favoriteCandis = [];
  bool _isSignedIn = false;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    )..forward();
    _loadFavorites();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final signedIn = prefs.getBool('isSignedIn') ??
        prefs.getBool('isSignIn') ??
        false;

    if (!signedIn) {
      setState(() {
        _isSignedIn = false;
        _favoriteCandis = [];
      });
      return;
    }

    final favoriteNames = prefs.getStringList('favoriteCandiNames') ?? [];
    final List<Candi> favList = [];

    for (var candi in candiList) {
      final isFavInList = favoriteNames.contains(candi.name);
      final isFavKey = prefs.getBool('favorite_${candi.name}') ?? false;
      if (isFavInList || isFavKey) {
        candi.isFavorite = true;
        favList.add(candi);
      }
    }

    setState(() {
      _isSignedIn = true;
      _favoriteCandis = favList;
    });
  }

  Future<void> _removeFavorite(Candi candi) async {
    final prefs = await SharedPreferences.getInstance();

    final favoriteNames = prefs.getStringList('favoriteCandiNames') ?? [];
    favoriteNames.remove(candi.name);
    await prefs.setStringList('favoriteCandiNames', favoriteNames);
    await prefs.setBool('favorite_${candi.name}', false);

    setState(() {
      _favoriteCandis.removeWhere((item) => item.name == candi.name);
      candi.isFavorite = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${candi.name} dihapus dari favorit')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Favorit Saya'),
        centerTitle: true,
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: !_isSignedIn
            ? Center(
                key: const ValueKey('locked'),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.lock,
                      size: 64,
                      color: Colors.deepPurple[200],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Silakan sign in untuk melihat favorit',
                      style: TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const SignInScreen(),
                          ),
                        ).then((_) {
                          _loadFavorites();
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Sign In'),
                    ),
                  ],
                ),
              )
            : _favoriteCandis.isEmpty
                ? Center(
                    key: const ValueKey('empty'),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ScaleTransition(
                          scale: Tween<double>(begin: 0.5, end: 1.0).animate(
                            CurvedAnimation(
                              parent: _animationController,
                              curve: Curves.elasticOut,
                            ),
                          ),
                          child: Icon(
                            Icons.favorite_border,
                            size: 80,
                            color: Colors.deepPurple[200],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Belum ada favorit',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.deepPurple[300],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tambahkan candi ke favorit dari detail screen',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.deepPurple[200],
                          ),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    key: const ValueKey('grid'),
                    padding: const EdgeInsets.all(8),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                    ),
                    itemCount: _favoriteCandis.length,
                    itemBuilder: (context, index) {
                      final Candi candi = _favoriteCandis[index];
                      return Stack(
                        children: [
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => DetailScreen(candi: candi),
                                ),
                              ).then((_) {
                                _loadFavorites();
                              });
                            },
                            child: Card(
                              elevation: 3,
                              margin: const EdgeInsets.all(8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Hero(
                                      tag: 'candi-${candi.name}',
                                      child: Image.asset(
                                        candi.imageAsset,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          candi.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          candi.location,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: Colors.grey[700],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: () => _removeFavorite(candi),
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                                padding: const EdgeInsets.all(6),
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.red,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
      ),
    );
  }
}
