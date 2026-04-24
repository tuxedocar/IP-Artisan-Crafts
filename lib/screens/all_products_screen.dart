import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart'; // import AppColors and AppTheme, supabase
import '../services/wishlist_controller.dart';
import 'product_details_screen.dart';

class AllProductsScreen extends StatefulWidget {
  const AllProductsScreen({super.key});

  @override
  State<AllProductsScreen> createState() => _AllProductsScreenState();
}

class _AllProductsScreenState extends State<AllProductsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _selectedCategory = 'ALL';
  late Future<List<Map<String, dynamic>>> _craftsFuture;
  RealtimeChannel? _craftsChannel;

  final List<String> _categories = [
    'ALL',
    'WEAVING',
    'ACCESSORIES',
    'POTTERY',
    'CARVING',
  ];

  @override
  void initState() {
    super.initState();
    _craftsFuture = _fetchCrafts();
    wishlistController.addListener(_onWishlistChanged);
    wishlistController.ensureLoaded();
    _subscribeToCraftChanges();
  }

  void _subscribeToCraftChanges() {
    _craftsChannel = supabase
        .channel('public:crafts:all_products')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'crafts',
          callback: (_) {
            if (!mounted) {
              return;
            }
            setState(() {
              _craftsFuture = _fetchCrafts();
            });
          },
        )
        .subscribe();
  }

  void _onWishlistChanged() {
    if (!mounted) {
      return;
    }
    setState(() {});
  }

  Future<List<Map<String, dynamic>>> _fetchCrafts() async {
    final response = await supabase
        .from('crafts')
        .select(
          'id, name, material, price, description, image_urls, status, artisan_id, artisans(id, name, community, region, story, photo_url)',
        )
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  String _resolveImageUrl(dynamic imageUrls) {
    if (imageUrls is List && imageUrls.isNotEmpty) {
      final first = imageUrls.first;
      if (first is String && first.trim().isNotEmpty) {
        return first;
      }
    }
    // Fallback if no images
    return 'https://picsum.photos/400/500?random=${imageUrls.hashCode}';
  }

  String _formatPrice(dynamic rawPrice) {
    if (rawPrice is num) {
      return 'P${rawPrice.toStringAsFixed(0)}';
    }
    final parsed = num.tryParse(rawPrice?.toString() ?? '');
    if (parsed != null) {
      return 'P${parsed.toStringAsFixed(0)}';
    }
    return 'P0';
  }

  Map<String, dynamic>? _extractArtisan(Map<String, dynamic> craft) {
    final dynamic raw = craft['artisans'];
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is List && raw.isNotEmpty && raw.first is Map) {
      return Map<String, dynamic>.from(raw.first as Map);
    }
    return null;
  }

  bool _matchesFilter(Map<String, dynamic> craft) {
    // 1. Check Category
    if (_selectedCategory != 'ALL') {
      final material = craft['material']?.toString().toUpperCase() ?? '';
      // We fake matching category for now based on keywords in material/name
      // since the DB might not have explicit 'category' column mapping perfectly.
      final name = craft['name']?.toString().toUpperCase() ?? '';

      bool matchesCategory = false;
      if (_selectedCategory == 'WEAVING' &&
          (material.contains('WEAVE') ||
              material.contains('FIBER') ||
              name.contains('WEAVE') ||
              name.contains('BANIG') ||
              name.contains('NITO'))) {
        matchesCategory = true;
      } else if (_selectedCategory == 'ACCESSORIES' &&
          (name.contains('EAR') ||
              name.contains('NECKLACE') ||
              name.contains('BELT') ||
              name.contains('BRACELET') ||
              material.contains('BEAD') ||
              material.contains('BRASS'))) {
        matchesCategory = true;
      } else if (_selectedCategory == 'POTTERY' &&
          (material.contains('CLAY') ||
              material.contains('MUD') ||
              name.contains('URN') ||
              name.contains('JAR'))) {
        matchesCategory = true;
      } else if (_selectedCategory == 'CARVING' &&
          (material.contains('WOOD') ||
              material.contains('HARDWOOD') ||
              name.contains('SET') ||
              name.contains('CARVED'))) {
        matchesCategory = true;
      }

      // If it doesn't match our rudimentary keyword extraction, and we're not on 'ALL', hide it.
      // (Unless we want to show everything if it's undefined. Let's just do a loose check).
      if (!matchesCategory) {
        // Just let it show if it doesn't strictly fit but there are few items, OR hide it?
        // Let's implement strict hiding to behave like a real filter.
        return false;
      }
    }

    // 2. Check Search Query
    if (_query.trim().isEmpty) return true;
    final artisan = _extractArtisan(craft);
    final haystack = [
      craft['name']?.toString() ?? '',
      craft['material']?.toString() ?? '',
      craft['description']?.toString() ?? '',
      artisan?['name']?.toString() ?? '',
      artisan?['community']?.toString() ?? '',
    ].join(' ').toLowerCase();

    return haystack.contains(_query.toLowerCase());
  }

  Future<void> _toggleWishlist(String craftId) async {
    final result = await wishlistController.toggle(craftId);

    if (!mounted) {
      return;
    }

    String message = 'Wishlist action failed.';
    if (result.status == WishlistActionStatus.needsAuth) {
      message = 'Please sign in first to save items to wishlist.';
    } else if (result.status == WishlistActionStatus.added) {
      message = 'Saved to wishlist.';
    } else if (result.status == WishlistActionStatus.removed) {
      message = 'Removed from wishlist.';
    } else if (result.error != null) {
      message = 'Wishlist action failed: ${result.error}';
    }

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _openProductDetails(Map<String, dynamic> craft) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProductDetailsScreen(craft: craft)),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'ALL':
        return Icons.grid_view;
      case 'WEAVING':
        return Icons.texture;
      case 'ACCESSORIES':
        return Icons.auto_awesome;
      case 'POTTERY':
        return Icons.local_cafe;
      case 'CARVING':
        return Icons.content_cut;
      default:
        return Icons.category;
    }
  }

  @override
  void dispose() {
    wishlistController.removeListener(_onWishlistChanged);
    if (_craftsChannel != null) {
      supabase.removeChannel(_craftsChannel!);
    }
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'All Products',
                      style: TextStyle(
                        fontFamily: 'serif',
                        fontSize: 36,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Discover the living traditions of the South.',
                      style: TextStyle(
                        fontFamily: 'sans-serif',
                        fontSize: 16,
                        color: AppColors.onSurface.withAlpha(150),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Search Bar
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (val) => setState(() => _query = val),
                        decoration: InputDecoration(
                          hintText: 'Search unique crafts...',
                          prefixIcon: const Icon(
                            Icons.search,
                            color: AppColors.outlineVariant,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          hintStyle: TextStyle(
                            color: AppColors.onSurface.withAlpha(100),
                            fontFamily: 'sans-serif',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Filter Chips
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _categories.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(width: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final cat = _categories[index];
                          final isSelected = cat == _selectedCategory;
                          return GestureDetector(
                            onTap: () =>
                                setState(() => _selectedCategory = cat),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: AppColors.primary.withAlpha(
                                            80,
                                          ),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _getCategoryIcon(cat),
                                    size: 16,
                                    color: isSelected
                                        ? Colors.white
                                        : AppColors.onSurface.withAlpha(150),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    cat,
                                    style: TextStyle(
                                      fontFamily: 'sans-serif',
                                      fontSize: 12,
                                      letterSpacing: 1.0,
                                      fontWeight: FontWeight.bold,
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.onSurface.withAlpha(150),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
            ),

            // Products Grid
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _craftsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SliverFillRemaining(
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return SliverFillRemaining(
                    child: Center(
                      child: Text(
                        'Error loading products: ${snapshot.error}',
                        style: const TextStyle(color: AppColors.onSurface),
                      ),
                    ),
                  );
                }

                final crafts = snapshot.data ?? [];
                final filtered = crafts.where(_matchesFilter).toList();

                if (filtered.isEmpty) {
                  return const SliverFillRemaining(
                    child: Center(
                      child: Text(
                        'No products found matching your search.',
                        style: TextStyle(
                          fontFamily: 'sans-serif',
                          color: AppColors.outlineVariant,
                        ),
                      ),
                    ),
                  );
                }

                return SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: AppSpacing.md,
                          mainAxisSpacing: AppSpacing.lg,
                          childAspectRatio:
                              0.65, // Adjust for taller image + text below
                        ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final item = filtered[index];
                      final artisan = _extractArtisan(item);
                      final tribeName =
                          artisan?['community']?.toString().toUpperCase() ??
                          'LOCAL ARTISAN';
                      final imageUrl = _resolveImageUrl(item['image_urls']);
                      final craftId = item['id']?.toString() ?? '';
                      final isSaved = wishlistController.isWishlisted(craftId);

                      return GestureDetector(
                        onTap: () => _openProductDetails(item),
                        child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Stack(
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    color: Colors.white,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.onSurface.withAlpha(5),
                                        blurRadius: 10,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      imageUrl,
                                      width: double.infinity,
                                      height: double.infinity,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: GestureDetector(
                                    onTap: () {
                                      if (craftId.isEmpty) {
                                        return;
                                      }
                                      _toggleWishlist(craftId);
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: AppColors.surface.withAlpha(200),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        isSaved
                                            ? Icons.favorite
                                            : Icons.favorite_border,
                                        size: 18,
                                        color: AppColors.primaryContainer,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            tribeName,
                            style: const TextStyle(
                              fontFamily: 'sans-serif',
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                              color: AppColors.tertiary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item['name']?.toString() ?? 'Product Name',
                            style: const TextStyle(
                              fontFamily: 'serif',
                              fontSize: 18,
                              color: AppColors.onSurface,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatPrice(item['price']),
                            style: const TextStyle(
                              fontFamily: 'sans-serif',
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryContainer,
                            ),
                          ),
                        ],
                      ),
                      );
                    }, childCount: filtered.length),
                  ),
                );
              },
            ),
            const SliverPadding(
              padding: EdgeInsets.only(bottom: AppSpacing.xl),
            ),
          ],
        ),
      ),
    );
  }
}
