import re

with open('lib/main.dart', 'r', encoding='utf-8') as f:
    text = f.read()

# Replace DashboardScreen with MainNavigationScreen
if 'import ''screens/main_navigation.dart'';' not in text:
    text = text.replace("import 'screens/dashboard_screen.dart';", "import 'screens/dashboard_screen.dart';\nimport 'screens/main_navigation.dart';")

text = text.replace("return session != null\n                ? const DashboardScreen()", "return session != null\n                ? const MainNavigationScreen()")

with open('lib/main.dart', 'w', encoding='utf-8') as f:
    f.write(text)

print('Updated main.dart')
