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

    # robust pattern: starts with bottomNavigationBar, ends when we see the final closing brace for the scaffold and then Widget _build or something else.
    # actually, all these files have ottomNavigationBar: Container and Widget _build right after the scaffold ends.
    # The Scaffold ends with ); and right after is Widget _something usually.

    # Find the bottomNavigationBar:
    nav_match = re.search(r'^\s*bottomNavigationBar: Container\([\s\S]*?\n\s*\);', text, re.MULTILINE)
    
    if nav_match:
        nav_text = nav_match.group(0)
        # We only want to remove from bottomNavigationBar to the end of that Container, leaving the ); which ends the Scaffold.
        # since it's ottomNavigationBar: Container(.....), let's match safely
        inner_match = re.search(r'^\s*bottomNavigationBar:\s*Container\([\s\S]*?\n\s*\),', text, re.MULTILINE)
        if inner_match:
            text = text.replace(inner_match.group(0), '')
            print('Removed bottom nav bar from', file)
        else:
            print('Could not find precise inner bottom nav pattern in', file)
            
    # Remove Widget _buildNavItem method
    nav_item_match = re.search(r'^\s*Widget _buildNavItem\([\s\S]*?^\s*}\n}?', text, re.MULTILINE)
    if nav_item_match:
        # replace leaving the last brace if it's the class closing brace
        replacement = '}' if nav_item_match.group(0).endswith('}\n}') else ''
        text = text.replace(nav_item_match.group(0), replacement)

    with open(file, 'w', encoding='utf-8') as f:
        f.write(text)

