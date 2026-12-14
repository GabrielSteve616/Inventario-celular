import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/inventory.dart';
import '../theme/maleta_theme.dart';
import 'bag_layout.dart';

/// Miniatura da mochila (com bolsos e itens) usada na lista de bolsas.
class BagPreview extends StatelessWidget {
  const BagPreview({super.key, required this.bag, this.width = 96, this.height = 110, this.highlight = const {}});
  final Bag bag;
  final double width;
  final double height;

  /// Bolsos destacados em âmbar (o que está aberto no momento).
  final Set<String> highlight;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: FittedBox(
      child: CustomPaint(
        size: BagLayout.compute(bag, 24).size,
        painter: _PreviewPainter(bag, highlight),
      ),
    ),
  );
}

class _PreviewPainter extends CustomPainter {
  _PreviewPainter(this.bag, this.highlight)
    : _sig = [
        bag.layout,
        ...highlight,
        for (final c in bag.compartments) '${c.id}${c.cols}${c.rows}',
        for (final i in bag.placedItems) '${i.compId}${i.x}${i.y}${i.w}${i.h}${i.category}',
      ].join('|');

  final Bag bag;
  final Set<String> highlight;
  final String _sig;

  @override
  void paint(Canvas canvas, Size size) {
    const s = 24.0;
    final layout = BagLayout.compute(bag, s);
    final style = BagStyle.of(bag.style);
    final isCase = bag.layout == BagLayoutKind.maleta;
    BagLayout.bodyPainter(bag, layout).paint(canvas, size);
    for (final c in bag.compartments) {
      final r = layout.panels[c.id];
      if (r == null) continue;
      final panel = RRect.fromRectAndRadius(r, const Radius.circular(7));
      canvas.drawRRect(
        panel,
        Paint()..color = isCase ? CaseColors.leatherDark : Color.lerp(style.highlight, style.base, .5)!,
      );
      if (c.kind == PocketKind.front) {
        canvas.drawRRect(panel, Paint()
          ..color = BagStyle.piping
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
      }
      final grid = Rect.fromLTWH(
        r.left + BagLayout.pad + BagLayout.border,
        r.top + BagLayout.header + BagLayout.pad + BagLayout.border,
        c.cols * s,
        c.rows * s,
      );
      canvas.drawRect(grid, Paint()..color = isCase ? CaseColors.lining : Maleta.lining);
      for (final it in bag.itemsIn(c.id)) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(grid.left + it.x! * s + 2, grid.top + it.y! * s + 2, it.w * s - 4, it.h * s - 4),
            const Radius.circular(4),
          ),
          Paint()..color = ItemCategory.byId(it.category).color,
        );
      }
      if (highlight.contains(c.id)) {
        canvas.drawRRect(panel.inflate(3), Paint()
          ..color = Maleta.amber
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PreviewPainter old) => old._sig != _sig;
}
