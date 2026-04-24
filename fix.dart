import 'dart:io';

void main() {
  var file = File('lib/main.dart');
  var text = file.readAsStringSync();
  text = text.replaceAll('.withOpacity(0.06)', '.withAlpha(15)');
  text = text.replaceAll('.withOpacity(0.15)', '.withAlpha(38)');
  text = text.replaceAll('.withOpacity(0.2)', '.withAlpha(51)');
  text = text.replaceAll('.withOpacity(0.3)', '.withAlpha(76)');
  text = text.replaceAll('.withOpacity(0.4)', '.withAlpha(102)');
  text = text.replaceAll('.withOpacity(0.5)', '.withAlpha(127)');
  text = text.replaceAll('.withOpacity(0.6)', '.withAlpha(153)');
  text = text.replaceAll('.withOpacity(0.7)', '.withAlpha(178)');
  text = text.replaceAll('.withOpacity(0.8)', '.withAlpha(204)');
  text = text.replaceAll('.withAlpha([int](0.4 * 255))', '.withAlpha(102)');
  text = text.replaceAll('.withAlpha([int](0.2 * 255))', '.withAlpha(51)');
  text = text.replaceAll('.withAlpha([int](0.15 * 255))', '.withAlpha(38)');
  text = text.replaceAll('.withAlpha([int](0.06 * 255))', '.withAlpha(15)');
  text = text.replaceAll('.withAlpha([int](0.8 * 255))', '.withAlpha(204)');
  text = text.replaceAll('.withAlpha([int](0.6 * 255))', '.withAlpha(153)');
  text = text.replaceAll('.withAlpha([int](0.7 * 255))', '.withAlpha(178)');
  text = text.replaceAll(
    'errorBuilder: (_, __, ___)',
    'errorBuilder: (context, error, stackTrace)',
  );
  file.writeAsStringSync(text);
}
