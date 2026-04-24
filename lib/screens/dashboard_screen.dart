import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart';
import '../services/inquiry_service.dart';
import '../services/wishlist_controller.dart';

import 'product_details_screen.dart';
import 'shop_navigation.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  late Future<List<Map<String, dynamic>>> _craftsFuture;
  RealtimeChannel? _craftsChannel;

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
        .channel('public:crafts:dashboard')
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
        .order('created_at', ascending: false)
        .limit(20);

    return List<Map<String, dynamic>>.from(response);
  }

  String _resolveImageUrl(dynamic imageUrls) {
    if (imageUrls is List && imageUrls.isNotEmpty) {
      final first = imageUrls.first;
      if (first is String && first.trim().isNotEmpty) {
        return first;
      }
    }
    return 'https://picsum.photos/600/400';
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
    if (raw is Map<String, dynamic>) {
      return raw;
    }
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    if (raw is List && raw.isNotEmpty && raw.first is Map) {
      return Map<String, dynamic>.from(raw.first as Map);
    }
    return null;
  }

  bool _matchesSearch(Map<String, dynamic> craft) {
    if (_query.trim().isEmpty) {
      return true;
    }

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

  Future<void> _showInquiryDialog({
    required String craftId,
    required String craftName,
  }) async {
    final TextEditingController messageController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text(
            'Send Inquiry',
            style: TextStyle(
              fontFamily: 'serif',
              fontWeight: FontWeight.bold,
              color: AppColors.onSurface,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                craftName,
                style: TextStyle(
                  fontFamily: 'sans-serif',
                  color: AppColors.onSurface.withAlpha(180),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: messageController,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Share your custom request details...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final message = messageController.text.trim();
                final result = await inquiryService.sendInquiry(
                  craftId: craftId,
                  message: message,
                );

                if (!dialogContext.mounted) {
                  return;
                }

                if (result.status == InquiryActionStatus.sent) {
                  Navigator.of(dialogContext).pop();
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text('Inquiry sent successfully.')),
                  );
                  return;
                }

                String errorMessage = 'Failed to send inquiry.';
                if (result.status == InquiryActionStatus.needsAuth) {
                  errorMessage = 'Please sign in first to send an inquiry.';
                } else if (result.status == InquiryActionStatus.invalidMessage) {
                  errorMessage = 'Inquiry message cannot be empty.';
                } else if (result.error != null) {
                  errorMessage = 'Failed to send inquiry: ${result.error}';
                }

                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(content: Text(errorMessage)),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryContainer,
              ),
              child: const Text('Send', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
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
      appBar: AppBar(
        backgroundColor: AppColors.surface.withAlpha(240),
        elevation: 0,
        title: const Text(
          'UGMAD',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryContainer,
            letterSpacing: 2.0,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.15,
              child: CustomPaint(painter: MotifPainter(spacing: 50)),
            ),
          ),
          SafeArea(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _craftsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryContainer,
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Text(
                        'Failed to load dashboard data: ${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'sans-serif',
                          color: AppColors.onSurface.withAlpha(180),
                        ),
                      ),
                    ),
                  );
                }

                final allCrafts = snapshot.data ?? const [];
                final visibleCrafts = allCrafts.where(_matchesSearch).toList();
                final spotlightArtisan = visibleCrafts
                    .map(_extractArtisan)
                    .whereType<Map<String, dynamic>>()
                    .cast<Map<String, dynamic>?>()
                    .firstWhere((a) => a != null, orElse: () => null);

                return ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  children: [
                    _buildHeroBanner(),
                    const SizedBox(height: AppSpacing.lg),
                    TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() {
                          _query = value;
                        });
                      },
                      decoration: InputDecoration(
                        hintText: 'Search craft, artisan, or community...',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        fillColor: AppColors.surfaceContainerLow,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                            width: 1.0,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _buildSectionHeader(
                      'Browse Heritage',
                      'SEE ALL',
                      onActionTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ShopNavigationScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildCategoryItem(Icons.waves, 'WEAVING'),
                        _buildCategoryItem(
                          Icons.diamond_outlined,
                          'ACCESSORIES',
                        ),
                        _buildCategoryItem(Icons.chair_alt, 'HOME DECOR'),
                        _buildCategoryItem(
                          Icons.local_florist_outlined,
                          'WELLNESS',
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _buildSectionHeader('Curated Picks', null),
                    const SizedBox(height: AppSpacing.md),
                    if (visibleCrafts.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'No crafts found for your current search.',
                          style: TextStyle(
                            color: AppColors.onSurface.withAlpha(180),
                            fontFamily: 'sans-serif',
                          ),
                        ),
                      )
                    else
                      _CuratedPicksCarousel(
                        crafts: visibleCrafts,
                        savedCraftIds: wishlistController.ids,
                        resolveImageUrl: _resolveImageUrl,
                        formatPrice: _formatPrice,
                        onToggleWishlist: _toggleWishlist,
                        onOpenDetails: _openProductDetails,
                        onInquire: ({required craftId, required craftName}) {
                          _showInquiryDialog(
                            craftId: craftId,
                            craftName: craftName,
                          );
                        },
                      ),
                    const SizedBox(height: AppSpacing.xl),
                    _buildSectionHeader('Artisan Spotlight', null),
                    const SizedBox(height: AppSpacing.md),
                    if (spotlightArtisan != null)
                      _ArtisanSpotlightCard(
                        artisan: spotlightArtisan,
                        fallbackImageUrl: 'https://picsum.photos/600/400',
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'No artisan profile available yet.',
                          style: TextStyle(
                            color: AppColors.onSurface.withAlpha(180),
                            fontFamily: 'sans-serif',
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xl),
                    _buildSummerBanner(),
                    const SizedBox(height: 40),
                  ],
                );
              },
            ),
          ),
        ],
      ),

    );
  }

  Widget _buildHeroBanner() {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        image: const DecorationImage(
          image: NetworkImage('https://picsum.photos/600/400'),
          fit: BoxFit.cover,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.onSurface.withAlpha(15),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              AppColors.onSurface.withAlpha(80),
              AppColors.onSurface.withAlpha(170),
            ],
            stops: const [0.3, 0.7, 1.0],
          ),
        ),
        padding: const EdgeInsets.all(AppSpacing.lg),
        alignment: Alignment.bottomLeft,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Support Local Artisans',
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Browse stories, discover crafts, and connect directly with makers.',
              style: TextStyle(
                fontFamily: 'sans-serif',
                fontSize: 13,
                color: Colors.white.withAlpha(220),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummerBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [AppColors.primaryContainer, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            bottom: -30,
            child: Icon(
              Icons.grid_on,
              size: 140,
              color: Colors.white.withAlpha(25),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Digital Loom Experiences',
                style: TextStyle(
                  fontFamily: 'serif',
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Save pieces you love and send inquiry threads directly from the dashboard.',
                style: TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 14,
                  color: Colors.white.withAlpha(220),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    String title,
    String? actionText, {
    VoidCallback? onActionTap,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'serif',
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.onSurface,
          ),
        ),
        if (actionText != null)
          GestureDetector(
            onTap: onActionTap,
            child: Text(
              actionText,
              style: const TextStyle(
                fontFamily: 'sans-serif',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryContainer,
                letterSpacing: 1.0,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCategoryItem(IconData icon, String label) {
    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColors.onSurface.withAlpha(6),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Icon(icon, color: AppColors.primaryContainer, size: 28),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'sans-serif',
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurface,
          ),
        ),
      ],
    );
  }
}

class _CuratedPicksCarousel extends StatefulWidget {
  const _CuratedPicksCarousel({
    required this.crafts,
    required this.savedCraftIds,
    required this.resolveImageUrl,
    required this.formatPrice,
    required this.onToggleWishlist,
    required this.onOpenDetails,
    required this.onInquire,
  });

  final List<Map<String, dynamic>> crafts;
  final Set<String> savedCraftIds;
  final String Function(dynamic imageUrls) resolveImageUrl;
  final String Function(dynamic rawPrice) formatPrice;
  final Future<void> Function(String craftId) onToggleWishlist;
  final void Function(Map<String, dynamic> craft) onOpenDetails;
  final void Function({required String craftId, required String craftName})
  onInquire;

  @override
  State<_CuratedPicksCarousel> createState() => _CuratedPicksCarouselState();
}

class _CuratedPicksCarouselState extends State<_CuratedPicksCarousel> {
  final PageController _pageController = PageController(viewportFraction: 0.88);
  int _currentPage = 0;

  String _categoryFor(Map<String, dynamic> craft) {
    final status = craft['status']?.toString().trim() ?? '';
    final material = craft['material']?.toString().trim() ?? '';
    final source = status.isNotEmpty ? status : material;
    return source.isEmpty ? 'HERITAGE CRAFT' : source.toUpperCase();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cards = widget.crafts.take(8).toList();

    return Column(
      children: [
        SizedBox(
          height: 380,
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() {
                _currentPage = index;
              });
            },
            itemCount: cards.length,
            itemBuilder: (context, index) {
              final craft = cards[index];
              final craftId = craft['id']?.toString() ?? '';
              final isSaved = widget.savedCraftIds.contains(craftId);

              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 8.0,
                ),
                child: GestureDetector(
                  onTap: () => widget.onOpenDetails(craft),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.onSurface.withAlpha(10),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(12),
                              ),
                              child: Image.network(
                                widget.resolveImageUrl(craft['image_urls']),
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    color: AppColors.surfaceContainerHighest,
                                    child: const Icon(
                                      Icons.image_not_supported,
                                      color: AppColors.primaryContainer,
                                    ),
                                  );
                                },
                              ),
                            ),
                            Positioned(
                              top: 12,
                              right: 12,
                              child: GestureDetector(
                                onTap: () {
                                  if (craftId.isEmpty) {
                                    return;
                                  }
                                  widget.onToggleWishlist(craftId);
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface.withAlpha(240),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isSaved
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color: AppColors.primaryContainer,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _categoryFor(craft),
                              style: const TextStyle(
                                fontFamily: 'sans-serif',
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.tertiary,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              craft['name']?.toString() ?? 'Untitled Craft',
                              style: const TextStyle(
                                fontFamily: 'serif',
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.formatPrice(craft['price']),
                              style: const TextStyle(
                                fontFamily: 'sans-serif',
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryContainer,
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () {
                                  if (craftId.isEmpty) {
                                    return;
                                  }
                                  widget.onInquire(
                                    craftId: craftId,
                                    craftName:
                                        craft['name']?.toString() ??
                                        'Craft item',
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryContainer,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  elevation: 0,
                                ),
                                child: const Text(
                                  'INQUIRE',
                                  style: TextStyle(
                                    fontFamily: 'sans-serif',
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            cards.length,
            (index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: index == _currentPage ? 8 : 6,
                height: index == _currentPage ? 8 : 6,
                decoration: BoxDecoration(
                  color: index == _currentPage
                      ? AppColors.primaryContainer
                      : AppColors.outlineVariant,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ArtisanSpotlightCard extends StatelessWidget {
  const _ArtisanSpotlightCard({
    required this.artisan,
    required this.fallbackImageUrl,
  });

  final Map<String, dynamic> artisan;
  final String fallbackImageUrl;

  @override
  Widget build(BuildContext context) {
    final name = artisan['name']?.toString() ?? 'Local Artisan';
    final community =
        artisan['community']?.toString() ?? 'Indigenous Community';
    final region = artisan['region']?.toString() ?? 'Philippines';
    final story = artisan['story']?.toString().trim();
    final photoUrl = artisan['photo_url']?.toString().trim();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.onSurface.withAlpha(10),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: Stack(
              children: [
                Image.network(
                  (photoUrl != null && photoUrl.isNotEmpty)
                      ? photoUrl
                      : fallbackImageUrl,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 180,
                      color: AppColors.surfaceContainerHighest,
                      child: const Icon(
                        Icons.person,
                        size: 48,
                        color: AppColors.primaryContainer,
                      ),
                    );
                  },
                ),
                Positioned(
                  bottom: AppSpacing.md,
                  left: AppSpacing.md,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'ARTISAN PROFILE',
                          style: TextStyle(
                            fontFamily: 'sans-serif',
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        name,
                        style: const TextStyle(
                          fontFamily: 'serif',
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        '$community, $region',
                        style: TextStyle(
                          fontFamily: 'sans-serif',
                          fontSize: 12,
                          color: Colors.white.withAlpha(210),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.format_quote,
                  color: AppColors.outlineVariant,
                  size: 32,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  story != null && story.isNotEmpty
                      ? '"$story"'
                      : '"Every handcrafted piece carries generations of skill, memory, and identity."',
                  style: TextStyle(
                    fontFamily: 'sans-serif',
                    fontStyle: FontStyle.italic,
                    fontSize: 14,
                    height: 1.5,
                    color: AppColors.onSurface.withAlpha(200),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
