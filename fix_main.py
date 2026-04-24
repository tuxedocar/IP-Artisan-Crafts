import re
with open('lib/main.dart', 'r', encoding='utf-8') as f:
    text = f.read()

text = text.replace('DashboardScreen()', 'MainNavigationScreen()')

with open('lib/main.dart', 'w', encoding='utf-8') as f:
    f.write(text)
