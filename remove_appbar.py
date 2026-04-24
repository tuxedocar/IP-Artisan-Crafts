'
import re

with open("lib/screens/all_products_screen.dart", "r", encoding="utf-8") as f:
    text = f.read()

pattern = r"appBar: AppBar\([\s\S]*?automaticallyImplyLeading: false,\n\s*\),"
text = re.sub(pattern, "", text)

with open("lib/screens/all_products_screen.dart", "w", encoding="utf-8") as f:
    f.write(text)

print("Removed empty AppBar.")
'
