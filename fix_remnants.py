import re

files = [
    'lib/screens/dashboard_screen.dart',
    'lib/screens/wishlist_screen.dart',
    'lib/screens/inquiries_screen.dart',
    'lib/screens/account_screen.dart',
    'lib/screens/all_products_screen.dart'
]

pattern = r'\n[ \t]*\],\n[ \t]*\),\n[ \t]*child: SafeArea\([\s\S]*?\n[ \t]*\),\n[ \t]*\);\n[ \t]*}'

for file in files:
    with open(file, 'r', encoding='utf-8') as f:
        text = f.read()

    match = re.search(pattern, text)
    if match:
        text = text.replace(match.group(0), '\n    );\n  }')
        with open(file, 'w', encoding='utf-8') as f:
            f.write(text)
        print('Fixed remnants in', file)
    else:
        print('Pattern not found in', file)
