import re
with open('lib/screens/dashboard_screen.dart', 'r', encoding='utf-8') as f:
    text = f.read()

text = text.replace('AllProductsScreen()', 'ShopNavigationScreen()')
if 'shop_navigation.dart' not in text:
    text = text.replace("import 'all_products_screen.dart';", "import 'all_products_screen.dart';\nimport 'shop_navigation.dart';")

with open('lib/screens/dashboard_screen.dart', 'w', encoding='utf-8') as f:
    f.write(text)
