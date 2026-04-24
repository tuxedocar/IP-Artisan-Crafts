import re

with open('lib/screens/wishlist_screen.dart', 'r', encoding='utf-8') as f:
    text = f.read()

# Replace the bottomNavigationBar block
nav_match = re.search(r'bottomNavigationBar: Container\([\s\S]*?Widget _buildWishlistItem', text)
if nav_match:
    new_nav = '''bottomNavigationBar: Container(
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
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildNavItem(
                  context,
                  Icons.home,
                  'HOME',
                  onNav: () => Navigator.popUntil(context, (route) => route.isFirst),
                ),
                _buildNavItem(
                  context,
                  Icons.grid_view,
                  'CRAFTS',
                  onNav: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const AllProductsScreen()),
                  ),
                ),
                _buildNavItem(
                  context,
                  Icons.shopping_basket,
                  'BASKET',
                  onNav: () {}, // Placeholder for basket
                ),
                _buildNavItem(
                  context,
                  Icons.favorite,
                  'WISHLIST',
                  isActive: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWishlistItem'''
    text = text.replace(nav_match.group(0), new_nav)

# Replace the _buildNavItem block
nav_item_match = re.search(r'Widget _buildNavItem[\s\S]*?}\n}', text)
if nav_item_match:
    new_nav_item = '''Widget _buildNavItem(
    BuildContext context,
    IconData icon,
    String label, {
    bool isActive = false,
    VoidCallback? onNav,
  }) {
    return GestureDetector(
      onTap: onNav,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              color: isActive
                  ? AppColors.surfaceContainerHighest
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: isActive
                  ? AppColors.primary
                  : AppColors.onSurface.withAlpha(150),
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
              color: isActive
                  ? AppColors.primary
                  : AppColors.onSurface.withAlpha(150),
            ),
          ),
        ],
      ),
    );
  }
}'''
    text = text.replace(nav_item_match.group(0), new_nav_item)

with open('lib/screens/wishlist_screen.dart', 'w', encoding='utf-8') as f:
    f.write(text)

print('Replaced')
