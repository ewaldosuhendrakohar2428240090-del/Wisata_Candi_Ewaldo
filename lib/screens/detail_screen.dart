import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wisata_candi/models/candi.dart';
import 'package:wisata_candi/screens/sign_in_screen.dart';
import 'package:wisata_candi/screens/sign_up_screen.dart';

class DetailScreen extends StatefulWidget {
  final Candi candi;
  const DetailScreen({super.key, required this.candi});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen>
    with SingleTickerProviderStateMixin {
  bool _isFavorite = false;
  late AnimationController _pageAnimationController;
  late Animation<double> _fadeIn;
  late Animation<Offset> _slideIn;

  @override
  void initState() {
    super.initState();
    _pageAnimationController = AnimationController(
      duration: const Duration(milliseconds: 450),
      vsync: this,
    )..forward();

    _fadeIn = CurvedAnimation(
      parent: _pageAnimationController,
      curve: Curves.easeOut,
    );
    _slideIn = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _pageAnimationController, curve: Curves.easeOut));

    _checkFavorite();
  }

  @override
  void dispose() {
    _pageAnimationController.dispose();
    super.dispose();
  }

  Future<void> _checkFavorite() async {
    final prefs = await SharedPreferences.getInstance();
    final favoriteNames = prefs.getStringList('favoriteCandiNames') ?? [];
    final bool isFav = favoriteNames.contains(widget.candi.name) ||
        (prefs.getBool('favorite_${widget.candi.name}') ?? false);

    setState(() {
      _isFavorite = isFav;
      widget.candi.isFavorite = isFav;
    });
  }

  Future<bool> _ensureSignedIn() async {
    final prefs = await SharedPreferences.getInstance();
    final bool signedIn = prefs.getBool('isSignedIn') ??
        prefs.getBool('isSignIn') ??
        false;

    if (signedIn) return true;

    if (!mounted) return false;

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Perlu Sign In'),
        content: const Text(
          'Silakan sign in atau sign up terlebih dahulu untuk menambahkan favorit.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Nanti'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SignInScreen()),
              ).then((_) => _checkFavorite());
            },
            child: const Text('Sign In'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SignUpScreen()),
              );
            },
            child: const Text('Sign Up'),
          ),
        ],
      ),
    );

    return false;
  }

  Future<void> _toggleFavorite() async {
    final canProceed = await _ensureSignedIn();
    if (!canProceed) return;

    final prefs = await SharedPreferences.getInstance();
    final newFav = !_isFavorite;

    // Simpan ke key per-candi
    await prefs.setBool('favorite_${widget.candi.name}', newFav);

    // Simpan juga ke string list favoriteCandiNames
    final favoriteNames = prefs.getStringList('favoriteCandiNames') ?? [];
    if (newFav) {
      if (!favoriteNames.contains(widget.candi.name)) {
        favoriteNames.add(widget.candi.name);
      }
    } else {
      favoriteNames.remove(widget.candi.name);
    }
    await prefs.setStringList('favoriteCandiNames', favoriteNames);

    setState(() {
      _isFavorite = newFav;
      widget.candi.isFavorite = newFav;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(newFav
              ? '${widget.candi.name} ditambahkan ke favorit'
              : '${widget.candi.name} dihapus dari favorit'),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FadeTransition(
        opacity: _fadeIn,
        child: SlideTransition(
          position: _slideIn,
          child: SingleChildScrollView(
            child: Column(
              children: [
                // DETAIL HEADER
                Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Hero(
                          tag: 'candi-${widget.candi.name}',
                          child: Image.asset(
                            widget.candi.imageAsset,
                            width: double.infinity,
                            height: 300,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 40,
                      left: 20,
                      child: Material(
                        color: Colors.white70,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => Navigator.pop(context),
                          child: const Padding(
                            padding: EdgeInsets.all(8.0),
                            child: Icon(
                              Icons.arrow_back,
                              color: Colors.deepPurple,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                // DETAIL INFO
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              widget.candi.name,
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _toggleFavorite,
                            icon: Icon(
                              _isFavorite ? Icons.favorite : Icons.favorite_border,
                              color: _isFavorite ? Colors.red : null,
                              size: 28,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Icon(Icons.place, color: Colors.red),
                          const SizedBox(width: 8),
                          const SizedBox(
                            width: 70,
                            child: Text(
                              'Lokasi',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Expanded(child: Text(': ${widget.candi.location}')),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.calendar_month, color: Colors.blue),
                          const SizedBox(width: 8),
                          const SizedBox(
                            width: 70,
                            child: Text(
                              'Dibangun',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Expanded(child: Text(': ${widget.candi.built}')),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.house, color: Colors.pink),
                          const SizedBox(width: 8),
                          const SizedBox(
                            width: 70,
                            child: Text(
                              'Tipe',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Expanded(child: Text(': ${widget.candi.type}')),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Divider(color: Colors.deepPurple.shade100),
                      const SizedBox(height: 8),
                      const Text(
                        'Deskripsi',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.candi.description,
                        textAlign: TextAlign.justify,
                        style: const TextStyle(height: 1.4),
                      ),
                      const SizedBox(height: 16),
                      Divider(color: Colors.deepPurple.shade100),
                      const SizedBox(height: 8),
                      const Text(
                        'Galeri',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 100,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: widget.candi.imageUrls.length,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: GestureDetector(
                                onTap: () => showDialog(
                                  context: context,
                                  builder: (_) => Dialog(
                                    child: CachedNetworkImage(
                                      imageUrl: widget.candi.imageUrls[index],
                                      placeholder: (context, url) =>
                                          const Center(child: CircularProgressIndicator()),
                                      errorWidget: (context, url, error) =>
                                          const Icon(Icons.error),
                                    ),
                                  ),
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: Colors.deepPurple.shade100,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: CachedNetworkImage(
                                      imageUrl: widget.candi.imageUrls[index],
                                      width: 140,
                                      height: 100,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) =>
                                          const Center(child: CircularProgressIndicator()),
                                      errorWidget: (context, url, error) =>
                                          const Icon(Icons.error),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Tap untuk memperbesar',
                        style: TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
