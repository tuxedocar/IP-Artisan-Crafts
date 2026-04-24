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

    # the structure is typically:
    # bottomNavigationBar: Container(
    #   decoration: ...
    #   child: SafeArea(
    #     child: Padding(
    #       padding: const EdgeInsets.symmetric(
    #         horizontal: 16.0,
    #         vertical: 8.0,
    #       ),
    #       child: Row(
    #         mainAxisAlignment: MainAxisAlignment.spaceBetween,
    #         children: [
    #           ...
    #         ],
    #       ),
    #     ),
    #   ),
    # ),

    pattern = r'\s*bottomNavigationBar:\s*Container\([\s\S]*?SafeArea\([\s\S]*?Row\([\s\S]*?children:\s*\[[\s\S]*?\]\s*,\s*\)\s*,\s*\)\s*,\s*\)\s*,\s*\)\s*,\s*'
    
    match = re.search(pattern, text)
    if match:
        text = text.replace(match.group(0), '\n')
        print('Removed bottom nav block from', file)
    else:
        # Fallback simpler pattern for specific variations
        pattern2 = r'\s*bottomNavigationBar:\s*Container\([\s\S]*?children:\s*\[[\s\S]*?\]\s*,?\s*\)\s*,?\s*\)\s*,?\s*\)\s*,?\s*\)\s*,?'
        match2 = re.search(pattern2, text)
        if match2:
            text = text.replace(match2.group(0), '\n')
            print('Removed fallback bottom nav block from', file)
            
    # Also remove _buildNavItem method
    # It starts with 'Widget _buildNavItem' and ends usually with '    );' \n '  }'
    nav_item_pattern = r'\n?\s*Widget _buildNavItem\([\s\S]*?GestureDetector\([\s\S]*?^\s*\);\n\s*}'
    
    # We can just match until we see the "Widget" of the next method or end of file }\n 
    # Actually, we can just do a very reliable text replacement for the whole function chunk
    nav_item_pattern_2 = r'[ \t]*Widget _buildNavItem\([\s\S]*?return GestureDetector\([\s\S]*?^\s*\);\n\s*}'
    nav_item_match = re.search(nav_item_pattern_2, text, re.MULTILINE)
    
    if nav_item_match:
        text = text.replace(nav_item_match.group(0), '')
        print('Removed _buildNavItem from', file)
        
    with open(file, 'w', encoding='utf-8') as f:
        f.write(text)

