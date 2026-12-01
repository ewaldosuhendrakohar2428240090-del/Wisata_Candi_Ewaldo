import 'package:flutter/material.dart';
import 'package:wisata_candi/models/candi.dart';
import 'package:wisata_candi/data/candi_data.dart';
import 'package:wisata_candi/screens/detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen>
    with SingleTickerProviderStateMixin {
  late List<Candi> _filteredCandi;
  String _searchQuery = '';
  late TextEditingController _searchController;
  late AnimationController _listAnimationController;

  @override
  void initState() {
    super.initState();
    _filteredCandi = candiList;
    _searchController = TextEditingController();
    _listAnimationController = AnimationController(
      duration: const Duration(milliseconds: 450),
      vsync: this,
    )..forward();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _listAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pencarian Candi')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: Colors.deepPurple[50],
              ),
              child: TextField(
                autofocus: false,
                onChanged: (query) {
                  setState(() {
                    _searchQuery = query;
                    if (query.isEmpty) {
                      _filteredCandi = candiList;
                    } else {
                      _filteredCandi = candiList
                          .where(
                            (candi) =>
                                candi.name.toLowerCase().contains(
                                      query.toLowerCase(),
                                    ) ||
                                candi.location.toLowerCase().contains(
                                      query.toLowerCase(),
                                    ),
                          )
                          .toList();
                    }
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Cari Candi...',
                  prefixIcon: const Icon(Icons.search),
                  border: InputBorder.none,
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                              _filteredCandi = candiList;
                            });
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                controller: _searchController,
              ),
            ),
          ),
          Expanded(
            child: _filteredCandi.isEmpty
                ? const Center(
                    child: Text(
                      'Tidak ada candi yang ditemukan',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.all(8),
                    child: ListView.builder(
                      itemCount: _filteredCandi.length,
                      itemBuilder: (context, index) {
                        final candi = _filteredCandi[index];
                        final animation = Tween<double>(begin: 0, end: 1).animate(
                          CurvedAnimation(
                            parent: _listAnimationController,
                            curve: Interval(
                              (index / _filteredCandi.length).clamp(0.0, 1.0),
                              ((index + 1) / _filteredCandi.length).clamp(0.0, 1.0),
                              curve: Curves.easeOut,
                            ),
                          ),
                        );
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => DetailScreen(candi: candi),
                              ),
                            );
                          },
                          child: FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.05),
                                end: Offset.zero,
                              ).animate(animation),
                              child: Card(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 4,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      width: 100,
                                      height: 100,
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Hero(
                                          tag: 'candi-${candi.name}',
                                          child: Image.asset(
                                            candi.imageAsset,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.all(8.0),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              candi.name,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              candi.location,
                                              style: TextStyle(
                                                color: Colors.grey[700],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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
