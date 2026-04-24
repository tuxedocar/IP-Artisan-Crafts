import 'dart:io';

void main() {
  final file = File('lib/screens/dashboard_screen.dart');
  var content = file.readAsStringSync();

  final startProd = content.indexOf('  Widget _buildProductCard({');
  if (startProd != -1) {
    var endProd = content.indexOf(
      '  Widget _buildNavItem(IconData icon, String label,',
      startProd,
    );
    if (endProd != -1) {
      content = content.substring(0, startProd) + content.substring(endProd);
    }
  }

  final startDot = content.indexOf('  Widget _buildDot(bool isActive) {');
  if (startDot != -1) {
    var endDot = content.indexOf('class _CuratedPicksCarousel', startDot);
    if (endDot != -1) {
      content = content.substring(0, startDot) + content.substring(endDot);
    }
  }

  file.writeAsStringSync(content);
}
