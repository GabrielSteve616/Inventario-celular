import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/inventory.dart';
import '../theme/maleta_theme.dart';
import 'item_art.dart';

/// Bloco do item na grade: fundo na cor da categoria e o desenho do item.
/// Itens personalizados (sem desenho) mostram o ícone da categoria e o nome.
class ItemTile extends StatelessWidget {
  const ItemTile({
    super.key,
    required this.item,
    required this.width,
    required this.height,
    this.selected = false,
    this.ghost = false,
    this.flash = false,
    this.showLabel = true,
  });

  final Item item;
  final double width;
  final double height;
  final bool selected;
  final bool ghost;
  final bool flash;

  /// Mostra o nome embaixo dos itens desenhados (desligado em prévias).
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final cat = ItemCategory.byId(item.category);
    final ring = selected || flash;
    final hasArt = ItemArt.has(item.kind);

    Widget content;
    if (hasArt) {
      // Etiqueta com o nome embaixo do desenho, quando o bloco tem espaço.
      final label = showLabel && width >= 50 && height >= 50;
      const labelH = 13.0;
      content = label
          ? Column(
              children: [
                Expanded(child: CustomPaint(size: Size.infinite, painter: ItemArtPainter(item.kind!))),
                Container(
                  height: labelH,
                  width: double.infinity,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: const BoxDecoration(
                    color: Color(0x99000000),
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(3)),
                  ),
                  child: Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xfff2ece0),
                      fontSize: 8.5,
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            )
          : CustomPaint(size: Size(width, height), painter: ItemArtPainter(item.kind!));
    } else {
      final showName = width >= 54 && height >= 26;
      final pad = math.min(5.0, math.min(width, height) * .12);
      final lines = ((height - pad * 2 - (height >= 52 ? 18 : 0)) / 14).floor().clamp(1, 4);
      content = Padding(
        padding: EdgeInsets.all(pad),
        child: !showName
            ? Center(
                child: Icon(cat.icon, size: math.min(width, height) * .55, color: Colors.white.withValues(alpha: .92)),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (height >= 52)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Icon(cat.icon, size: 14, color: Colors.white.withValues(alpha: .8)),
                    ),
                  Flexible(
                    child: Text(
                      item.name,
                      maxLines: lines,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                        shadows: [Shadow(color: Color(0x99000000), blurRadius: 2)],
                      ),
                    ),
                  ),
                ],
              ),
      );
    }

    final ringColor = flash ? Colors.white : Maleta.amber;
    return Semantics(
      label: '${item.name}, ${cat.label}, ${item.w} por ${item.h}',
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          gradient: hasArt
              ? RadialGradient(
                  radius: 1.1,
                  colors: [cat.color.withValues(alpha: .38), cat.color.withValues(alpha: .16)],
                )
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.lerp(cat.color, Colors.white, .2)!,
                    cat.color,
                    Color.lerp(cat.color, Colors.black, .28)!,
                  ],
                ),
          border: Border.all(
            color: ring ? ringColor : cat.color.withValues(alpha: hasArt ? .75 : .4),
            width: ring ? 2.2 : 1,
          ),
          boxShadow: ring ? [BoxShadow(color: ringColor.withValues(alpha: .5), blurRadius: 12)] : null,
        ),
        child: Opacity(opacity: ghost ? .25 : 1, child: content),
      ),
    );
  }
}
