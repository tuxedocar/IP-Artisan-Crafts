import 'package:flutter/material.dart';
import '../main.dart';
import 'all_products_screen.dart';
import 'wishlist_screen.dart';

class ShopNavigationScreen extends StatefulWidget {
  final int initialIndex;
  const ShopNavigationScreen({super.key, this.initialIndex = 0});

  @override
  State<ShopNavigationScreen> createState() => _ShopNavigationScreenState();
}

class _ShopNavigationScreenState extends State<ShopNavigationScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  final List<Widget> _screens = [
    const AllProductsScreen(),
    const Scaffold(body: Center(child: Text('Basket Placeholder'))), // Basket Placeholder
    const WishlistScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          boxShadow: [
            BoxShadow(
              color: AppColors.onSurface.withAlpha(10),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildNavItem(
                  context,
                  Icons.home,
                  'HOME',
                  onTap: () => Navigator.popUntil(context, (route) => route.isFirst),
                ),
                _buildNavItem(
                  context,
                  Icons.grid_view,
                  'CRAFTS',
                  isActive: _currentIndex == 0,
                  onTap: () {
                    setState(() {
                      _currentIndex = 0;
                    });
                  },
                ),
                _buildNavItem(
                  context,
                  Icons.shopping_basket,
                  'BASKET',
                  isActive: _currentIndex == 1,
                  onTap: () {
                    setState(() {
                      _currentIndex = 1;
                    });
                  },
                ),
                _buildNavItem(
                  context,
                  Icons.favorite,
                  'WISHLIST',
                  isActive: _currentIndex == 2,
                  onTap: () {
                    setState(() {
                      _currentIndex = 2;
                    });
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context,
    IconData icon,
    String label, {
    bool isActive = false,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              color: isActive ? AppColors.surfaceContainerHighest : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: isActive ? AppColors.primary : AppColors.onSurface.withAlpha(150),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'sans-serif',
              fontSize: 10,
              fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
              letterSpacing: 1.0,
              color: isActive ? AppColors.primary : AppColors.onSurface.withAlpha(150),
            ),
          ),
        ],
      ),
    );
  }
}
