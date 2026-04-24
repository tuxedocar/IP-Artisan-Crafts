import 'package:flutter/material.dart';

import '../main.dart';
import '../services/wishlist_controller.dart';
import 'product_details_screen.dart';
import 'shop_navigation.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  late Future<List<Map<String, dynamic>>> _wishlistFuture;

  @override
  void initState() {
    super.initState();
    wishlistController.addListener(_onWishlistChanged);
    _wishlistFuture = wishlistController.fetchWishlistedCrafts();
  }

  void _onWishlistChanged() {
    if (!mounted) {
      return;
    }
    setState(() {
      _wishlistFuture = wishlistController.fetchWishlistedCrafts();
    });
  }

  @override
  void dispose() {
    wishlistController.removeListener(_onWishlistChanged);
    super.dispose();
  }

  String _resolveImageUrl(dynamic imageUrls) {
    if (imageUrls is List && imageUrls.isNotEmpty) {
      final first = imageUrls.first;
      if (first is String && first.trim().isNotEmpty) {
        return first;
      }
    }
    return 'https://picsum.photos/400/500?seed=wishlist';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface.withAlpha(240),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu, color: AppColors.primaryContainer),
          onPressed: () {},
        ),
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
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              children: [
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'Your Wishlist',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 40,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'A curated collection of your favorite ancestral crafts.',
                  style: TextStyle(
                    fontFamily: 'sans-serif',
                    fontSize: 14,
                    color: AppColors.onSurface.withAlpha(180),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                FutureBuilder<List<Map<String, dynamic>>>(
                  future: _wishlistFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primaryContainer,
                          ),
                        ),
                      );
                    }

                    if (snapshot.hasError) {
                      return Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Unable to load your wishlist right now. ${snapshot.error}',
                          style: TextStyle(
                            color: AppColors.onSurface.withAlpha(180),
                            fontFamily: 'sans-serif',
                          ),
                        ),
                      );
                    }

                    final crafts = snapshot.data ?? const [];
                    if (crafts.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Your wishlist is empty.',
                              style: TextStyle(
                                fontFamily: 'serif',
                                fontSize: 24,
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Save pieces from any product card and they will appear here instantly.',
                              style: TextStyle(
                                color: AppColors.onSurface.withAlpha(180),
                                fontFamily: 'sans-serif',
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return GridView.builder(
                      itemCount: crafts.length,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: AppSpacing.lg,
                        crossAxisSpacing: AppSpacing.md,
                        childAspectRatio: 0.56,
                      ),
                      itemBuilder: (context, index) {
                        final craft = crafts[index];
                        final craftId = craft['id']?.toString() ?? '';
                        final category =
                            (craft['status']?.toString().trim().isNotEmpty ?? false)
                            ? craft['status'].toString().toUpperCase()
                            : (craft['material']?.toString().toUpperCase() ??
                                  'HERITAGE CRAFT');

                        return _buildWishlistItem(
                          imageUrl: _resolveImageUrl(craft['image_urls']),
                          category: category,
                          title: craft['name']?.toString() ?? 'Untitled Craft',
                          price: _formatPrice(craft['price']),
                          onTap: () => _openProductDetails(craft),
                          onUnsave: () {
                            if (craftId.isEmpty) {
                              return;
                            }
                            _toggleWishlist(craftId);
                          },
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.xl),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                    vertical: AppSpacing.xl,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Looking for more?',
                        style: TextStyle(
                          fontFamily: 'serif',
                          fontSize: 24,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Explore more ancestral masterpieces curated from the heart of the South.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'sans-serif',
                          fontSize: 14,
                          color: AppColors.onSurface.withAlpha(200),
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ShopNavigationScreen(),
                            ),
                          );
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: AppSpacing.md,
                          ),
                          splashFactory: NoSplash.splashFactory,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Text(
                              'BROWSE COLLECTIONS',
                              style: TextStyle(
                                fontFamily: 'sans-serif',
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.5,
                                color: AppColors.primary,
                              ),
                            ),
                            SizedBox(width: AppSpacing.sm),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl * 2),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWishlistItem({
    required String imageUrl,
    required String category,
    required String title,
    required String price,
    required VoidCallback onTap,
    required VoidCallback onUnsave,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: AppColors.primaryContainer.withAlpha(100),
                        child: const Icon(
                          Icons.image_not_supported,
                          color: AppColors.primaryContainer,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: AppSpacing.sm,
                  right: AppSpacing.sm,
                  child: GestureDetector(
                    onTap: onUnsave,
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.xs * 1.5),
                      decoration: BoxDecoration(
                        color: AppColors.surface.withAlpha(230),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.favorite,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            category,
            style: const TextStyle(
              fontFamily: 'sans-serif',
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: AppColors.tertiary,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'serif',
              fontSize: 20,
              color: AppColors.onSurface,
              height: 1.2,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Text(
            price,
            style: const TextStyle(
              fontFamily: 'sans-serif',
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
