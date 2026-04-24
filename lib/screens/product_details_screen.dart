import 'package:flutter/material.dart';

import '../main.dart';
import '../services/inquiry_service.dart';
import '../services/wishlist_controller.dart';

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({
    super.key,
    required this.craft,
  });

  final Map<String, dynamic> craft;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  bool _showArtisanStory = true;
  bool _showMaterialCare = true;

  String get _craftId => widget.craft['id']?.toString() ?? '';

  String _resolveImageUrl(dynamic imageUrls) {
    if (imageUrls is List && imageUrls.isNotEmpty) {
      final first = imageUrls.first;
      if (first is String && first.trim().isNotEmpty) {
        return first;
      }
    }
    return 'https://picsum.photos/900/1400?seed=craft-detail';
  }

  String _formatPrice(dynamic rawPrice) {
    if (rawPrice is num) {
      return '₱${rawPrice.toStringAsFixed(0)}';
    }
    final parsed = num.tryParse(rawPrice?.toString() ?? '');
    if (parsed != null) {
      return '₱${parsed.toStringAsFixed(0)}';
    }
    return '₱0';
  }

  Map<String, dynamic>? _extractArtisan() {
    final dynamic raw = widget.craft['artisans'];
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

  Future<void> _toggleWishlist() async {
    if (_craftId.isEmpty) {
      return;
    }

    final result = await wishlistController.toggle(_craftId);
    if (!mounted) {
      return;
    }

    String message = 'Wishlist update failed.';
    if (result.status == WishlistActionStatus.needsAuth) {
      message = 'Please sign in first to save items to wishlist.';
    } else if (result.status == WishlistActionStatus.added) {
      message = 'Saved to wishlist.';
    } else if (result.status == WishlistActionStatus.removed) {
      message = 'Removed from wishlist.';
    } else if (result.error != null) {
      message = 'Wishlist update failed: ${result.error}';
    }

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showInquiryDialog() async {
    final messageController = TextEditingController();
    final budgetController = TextEditingController();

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
                widget.craft['name']?.toString() ?? 'Craft Item',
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
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: budgetController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: 'Optional budget (PHP)',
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
                if (_craftId.isEmpty) {
                  return;
                }

                final result = await inquiryService.sendInquiry(
                  craftId: _craftId,
                  message: messageController.text,
                  budget: budgetController.text,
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

    messageController.dispose();
    budgetController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final artisan = _extractArtisan();
    final title = widget.craft['name']?.toString() ?? 'Untitled Craft';
    final category = ((widget.craft['status']?.toString().trim().isNotEmpty ?? false)
            ? widget.craft['status']
            : widget.craft['material'])
        ?.toString()
        .toUpperCase();
    final location = [
      artisan?['community']?.toString() ?? 'Indigenous Community',
      artisan?['region']?.toString() ?? 'Mindanao',
    ].where((value) => value.trim().isNotEmpty).join(', ');

    return AnimatedBuilder(
      animation: wishlistController,
      builder: (context, child) {
        final isSaved = wishlistController.isWishlisted(_craftId);

        return Scaffold(
          backgroundColor: AppColors.surface,
          body: Stack(
            children: [
              Positioned.fill(
                child: Opacity(
                  opacity: 0.12,
                  child: CustomPaint(painter: MotifPainter(spacing: 50)),
                ),
              ),
              CustomScrollView(
                slivers: [
                  SliverAppBar(
                    pinned: true,
                    floating: false,
                    expandedHeight: 64,
                    backgroundColor: AppColors.surface.withAlpha(242),
                    elevation: 0,
                    leading: IconButton(
                      icon: const Icon(
                        Icons.arrow_back,
                        color: AppColors.primary,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    title: const Text(
                      'Artisan Heritage',
                      style: TextStyle(
                        fontFamily: 'serif',
                        fontWeight: FontWeight.bold,
                        fontSize: 34,
                        color: AppColors.onSurface,
                      ),
                    ),
                    centerTitle: true,
                    actions: [
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.sm),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.shopping_bag_outlined,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SliverToBoxAdapter(
                    child: Stack(
                      children: [
                        AspectRatio(
                          aspectRatio: 0.74,
                          child: Image.network(
                            _resolveImageUrl(widget.craft['image_urls']),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: AppColors.surfaceContainerHighest,
                                child: const Icon(
                                  Icons.image_not_supported,
                                  color: AppColors.primaryContainer,
                                  size: 42,
                                ),
                              );
                            },
                          ),
                        ),
                        Positioned(
                          right: AppSpacing.lg,
                          bottom: AppSpacing.lg,
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: AppColors.surface.withAlpha(238),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.onSurface.withAlpha(13),
                                  blurRadius: 30,
                                  offset: const Offset(0, 16),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.search,
                              size: 20,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Container(
                      color: AppColors.surfaceContainerLow,
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.lg,
                        AppSpacing.lg,
                        AppSpacing.xl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      category ?? 'HERITAGE COLLECTION',
                                      style: const TextStyle(
                                        fontFamily: 'sans-serif',
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.8,
                                        color: AppColors.tertiary,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Text(
                                      title,
                                      style: const TextStyle(
                                        fontFamily: 'serif',
                                        fontSize: 46,
                                        height: 1.04,
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.location_on,
                                          size: 18,
                                          color:
                                              AppColors.onSurface.withAlpha(170),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            location,
                                            style: TextStyle(
                                              fontFamily: 'sans-serif',
                                              fontSize: 18,
                                              color: AppColors.onSurface
                                                  .withAlpha(200),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              InkWell(
                                onTap: _toggleWishlist,
                                borderRadius: BorderRadius.circular(18),
                                child: Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Icon(
                                    isSaved
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _formatPrice(widget.craft['price']),
                                style: const TextStyle(
                                  fontFamily: 'sans-serif',
                                  fontSize: 48,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          _buildExpandableCard(
                            title: 'ARTISAN STORY',
                            isExpanded: _showArtisanStory,
                            onTap: () {
                              setState(() {
                                _showArtisanStory = !_showArtisanStory;
                              });
                            },
                            child: _buildArtisanStory(artisan),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _buildExpandableCard(
                            title: 'MATERIAL & CARE',
                            isExpanded: _showMaterialCare,
                            onTap: () {
                              setState(() {
                                _showMaterialCare = !_showMaterialCare;
                              });
                            },
                            child: _buildMaterialCare(
                              widget.craft['material']?.toString() ??
                                  'Natural fibers',
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Reviews',
                                style: TextStyle(
                                  fontFamily: 'serif',
                                  fontSize: 44,
                                  color: AppColors.onSurface,
                                ),
                              ),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.star,
                                    color: AppColors.tertiary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '4.9',
                                    style: TextStyle(
                                      fontFamily: 'sans-serif',
                                      fontWeight: FontWeight.w700,
                                      fontSize: 24,
                                      color: AppColors.onSurface.withAlpha(230),
                                    ),
                                  ),
                                  Text(
                                    ' (12)',
                                    style: TextStyle(
                                      fontFamily: 'sans-serif',
                                      fontSize: 20,
                                      color: AppColors.onSurface.withAlpha(130),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          SizedBox(
                            height: 220,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: 3,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: AppSpacing.md),
                              itemBuilder: (context, index) {
                                return _ReviewCard(index: index);
                              },
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: () {},
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(
                                  color: AppColors.outlineVariant.withAlpha(92),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                foregroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.md,
                                ),
                              ),
                              child: const Text(
                                'READ ALL 12 REVIEWS',
                                style: TextStyle(
                                  fontFamily: 'sans-serif',
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.4,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 96),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          bottomNavigationBar: Container(
            color: AppColors.surfaceContainerLow,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.primaryContainer],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.onSurface.withAlpha(13),
                            blurRadius: 30,
                            offset: const Offset(0, 14),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Basket flow will be connected next.'),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          shadowColor: Colors.transparent,
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(64),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        icon: const Icon(Icons.shopping_bag_outlined),
                        label: const Text(
                          'ADD TO BASKET',
                          style: TextStyle(
                            fontFamily: 'sans-serif',
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: IconButton(
                      onPressed: _showInquiryDialog,
                      icon: const Icon(Icons.chat_bubble, color: AppColors.onSurface),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildExpandableCard({
    required String title,
    required bool isExpanded,
    required VoidCallback onTap,
    required Widget child,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: AppColors.onSurface.withAlpha(9),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'sans-serif',
                        fontSize: 24,
                        letterSpacing: 0.4,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: AppColors.onSurface.withAlpha(170),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState: isExpanded
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: child,
            ),
            secondChild: const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildArtisanStory(Map<String, dynamic>? artisan) {
    final photo = artisan?['photo_url']?.toString().trim();
    final name = artisan?['name']?.toString() ?? 'Nanay Elena';
    final storyText = artisan?['story']?.toString().trim() ?? '';
    final hasStory = storyText.isNotEmpty;
    final story = hasStory
        ? storyText
        : 'The patterns come to me while I rest. I follow the threads and the memory of our elders.';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            (photo != null && photo.isNotEmpty)
                ? photo
                : 'https://picsum.photos/200/200?seed=artisan',
            width: 64,
            height: 64,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                width: 64,
                height: 64,
                color: AppColors.surfaceContainerHighest,
                child: const Icon(
                  Icons.person,
                  color: AppColors.primaryContainer,
                ),
              );
            },
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Master Weaver · 40 Years Experience',
                style: TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 16,
                  color: AppColors.tertiary.withAlpha(220),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '"$story"',
                style: TextStyle(
                  fontFamily: 'sans-serif',
                  height: 1.45,
                  fontSize: 17,
                  color: AppColors.onSurface.withAlpha(210),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMaterialCare(String material) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              const Icon(Icons.spa, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      material,
                      style: const TextStyle(
                        fontFamily: 'sans-serif',
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      'Natural fibers',
                      style: TextStyle(
                        fontFamily: 'sans-serif',
                        fontSize: 16,
                        color: AppColors.onSurface.withAlpha(160),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Row(
            children: [
              const Icon(Icons.cleaning_services, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Spot Clean',
                      style: TextStyle(
                        fontFamily: 'sans-serif',
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      'Cold water only',
                      style: TextStyle(
                        fontFamily: 'sans-serif',
                        fontSize: 16,
                        color: AppColors.onSurface.withAlpha(160),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    const reviewers = <String>['SOPHIA M.', 'DAVID R.', 'LIA T.'];
    const reviews = <String>[
      'The craftsmanship is beyond words. You can feel the texture of the abaca and the soul of the weave.',
      'A striking centerpiece. The story card made me appreciate every symbol and stitch even more.',
      'Special work. The palette feels warm and grounded, and the details are incredibly refined.',
    ];

    final idx = index.clamp(0, reviewers.length - 1);
    return Container(
      width: 300,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.onSurface.withAlpha(8),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                reviewers[idx],
                style: const TextStyle(
                  fontFamily: 'sans-serif',
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                  color: AppColors.onSurface,
                ),
              ),
              const Spacer(),
              Text(
                '2 weeks ago',
                style: TextStyle(
                  fontFamily: 'sans-serif',
                  color: AppColors.onSurface.withAlpha(120),
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: List<Widget>.generate(
              5,
              (_) => const Padding(
                padding: EdgeInsets.only(right: 2),
                child: Icon(Icons.star, size: 14, color: AppColors.tertiary),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: Text(
              '"${reviews[idx]}"',
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'sans-serif',
                height: 1.45,
                fontSize: 18,
                color: AppColors.onSurface.withAlpha(230),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
