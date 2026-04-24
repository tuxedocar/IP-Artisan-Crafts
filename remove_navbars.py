import re

files = [
    'lib/screens/dashboard_screen.dart',
    'lib/screens/wishlist_screen.dart',
    'lib/screens/inquiries_screen.dart',
    'lib/screens/account_screen.dart',
    'lib/screens/all_products_screen.dart'
]

for file in files:
    with open(file, 'r', encoding='utf-8') as f:
        text = f.read()

    # Find and remove bottomNavigationBar block
    # It starts from 'bottomNavigationBar: Container(' and ends before 'Widget _build' or the end of the build method
    # Since they have different inner contents, we'll look for bottomNavigationBar: .*?, up until the next Widget declaration or the end of the class.

    nav_match = re.search(r'bottomNavigationBar:[\s\S]*?(?=\n\s*Widget _build|\n}\n?$)', text)
    if nav_match:
        text = text.replace(nav_match.group(0), '')
        print(f'Removed bottomNavigationBar from {file}')

    # Optionally remove _buildNavItem if it exists
    nav_item_match = re.search(r'Widget _buildNavItem[\s\S]*?}\n}', text)
    if nav_item_match:
        text = text.replace(nav_item_match.group(0), '')
        print(f'Removed _buildNavItem from {file}')

    with open(file, 'w', encoding='utf-8') as f:
        f.write(text)

