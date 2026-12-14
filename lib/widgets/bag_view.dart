import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/grid_logic.dart';
import '../models/inventory.dart';
import '../theme/maleta_theme.dart';
import 'bag_layout.dart';
import 'item_tile.dart';

/// Dados carregados durante o arraste. [rotated] pode mudar no meio do
/// arraste (botão Girar), e o bloco flutuante acompanha.
class DragPayload {
  DragPayload(this.item);
  final Item item;
  final ValueNotifier<bool> rotated = ValueNotifier(false);
  int get w => rotated.value ? item.h : item.w;
  int get h => rotated.value ? item.w : item.h;
}

/// Bloco flutuante que segue o dedo durante o arraste.
class DragFeedback extends StatelessWidget {
  const DragFeedback({super.key, required this.payload, required this.cell});
  final DragPayload payload;
  final double cell;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: ValueListenableBuilder<bool>(
      valueListenable: payload.rotated,
      builder: (context, rotated, child) => Opacity(
        opacity: .92,
        child: ItemTile(
          item: payload.item,
          width: payload.w * cell - 2,
          height: payload.h * cell - 2,
          selected: true,
        ),
      ),
    ),
  );
}

/// Chamado ao soltar um item num bolso. Retorna se o item foi aceito.
typedef DropHandler = bool Function(Item item, String compId, int x, int y, int w, int h);

/// A mochila inteira: corpo desenhado e cada bolso com sua grade.
class BagView extends StatelessWidget {
  const BagView({
    super.key,
    required this.bag,
    required this.layout,
    required this.onTap,
    required this.onDrop,
    this.selectedId,
    this.flashId,
    this.onDragChanged,
  });

  final Bag bag;
  final BagLayout layout;
  final String? selectedId;
  final String? flashId;
  final ValueChanged<Item> onTap;
  final DropHandler onDrop;
  final ValueChanged<DragPayload?>? onDragChanged;

  @override
  Widget build(BuildContext context) {
    final style = BagStyle.of(bag.style);
    return SizedBox.fromSize(
      size: layout.size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: CustomPaint(painter: BagLayout.bodyPainter(bag, layout))),
          for (final c in bag.compartments)
            if (layout.panels[c.id] case final r?)
              Positioned.fromRect(
                rect: r,
                child: CompartmentPanel(
                  key: ValueKey('panel-${c.id}'),
                  bag: bag,
                  comp: c,
                  cell: layout.cell,
                  style: style,
                  selectedId: selectedId,
                  flashId: flashId,
                  onTap: onTap,
                  onDrop: onDrop,
                  onDragChanged: onDragChanged,
                ),
              ),
        ],
      ),
    );
  }
}

/// Um bolso: tecido, zíper (ou elástico, nas laterais), nome e a grade.
class CompartmentPanel extends StatelessWidget {
  const CompartmentPanel({
    super.key,
    required this.bag,
    required this.comp,
    required this.cell,
    required this.style,
    required this.onTap,
    required this.onDrop,
    this.selectedId,
    this.flashId,
    this.onDragChanged,
  });

  final Bag bag;
  final Compartment comp;
  final double cell;
  final BagStyle style;
  final String? selectedId;
  final String? flashId;
  final ValueChanged<Item> onTap;
  final DropHandler onDrop;
  final ValueChanged<DragPayload?>? onDragChanged;

  @override
  Widget build(BuildContext context) {
    final isCase = bag.layout == BagLayoutKind.maleta;
    final side = comp.kind == PocketKind.side;
    final front = comp.kind == PocketKind.front;
    final header = isCase ? _Header.caseLid : (side ? _Header.elastic : _Header.zipper);
    final fabric = isCase
        ? CaseColors.leatherDark
        : side
        ? Color.lerp(style.highlight, Colors.black, .25)!
        : Color.lerp(style.highlight, style.base, comp.kind == PocketKind.base ? .85 : .45)!;
    final used = bag.itemsIn(comp.id).fold(0, (s, i) => s + i.area);
    return Container(
      decoration: BoxDecoration(
        color: fabric,
        borderRadius: BorderRadius.circular(side ? 10 : 7),
        // bolsos frontais da Bagaggio têm contorno claro
        border: Border.all(
          color: front
              ? BagStyle.piping
              : isCase
              ? CaseColors.metalDark
              : Colors.black.withValues(alpha: .55),
        ),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: BagLayout.header,
            child: CustomPaint(
              painter: _HeaderPainter(header),
              child: Padding(
                padding: EdgeInsets.only(left: 6, right: header == _Header.zipper ? 16 : 5, bottom: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          comp.name,
                          maxLines: 1,
                          style: const TextStyle(
                            color: Color(0xffe9e2d2),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .3,
                          ),
                        ),
                      ),
                    ),
                    if (comp.cols >= 3) const SizedBox(width: 6),
                    if (comp.cols >= 3)
                      Text(
                        '$used/${comp.capacity}',
                        style: const TextStyle(
                          color: Color(0x99e9e2d2),
                          fontSize: 8.5,
                          fontWeight: FontWeight.w600,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(BagLayout.pad),
            child: CompartmentGrid(
              bag: bag,
              comp: comp,
              cell: cell,
              lining: isCase ? CaseColors.lining : Maleta.lining,
              selectedId: selectedId,
              flashId: flashId,
              onTap: onTap,
              onDrop: onDrop,
              onDragChanged: onDragChanged,
            ),
          ),
        ],
      ),
    );
  }
}

enum _Header { zipper, elastic, caseLid }

/// Faixa do topo do bolso: zíper prateado com puxador, elástico nos bolsos
/// laterais abertos ou um friso de metal no interior da maleta.
class _HeaderPainter extends CustomPainter {
  const _HeaderPainter(this.kind);
  final _Header kind;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height - 3;
    if (kind == _Header.caseLid) {
      canvas.drawRect(Rect.fromLTWH(3, size.height - 3, size.width - 6, 1.6), Paint()..color = CaseColors.metal);
      return;
    }
    if (kind == _Header.elastic) {
      // elástico listrado
      final band = Rect.fromLTWH(0, size.height - 5, size.width, 4);
      canvas.drawRect(band, Paint()..color = const Color(0xff15161a));
      final stripe = Paint()..color = Colors.white.withValues(alpha: .18);
      for (var x = 0.0; x < size.width; x += 4) {
        canvas.drawRect(Rect.fromLTWH(x, band.top, 1.5, band.height), stripe);
      }
      return;
    }
    // trilho do zíper
    canvas.drawLine(
      Offset(3, y),
      Offset(size.width - 3, y),
      Paint()
        ..color = const Color(0xff141518)
        ..strokeWidth = 4,
    );
    final tooth = Paint()..color = BagStyle.silver;
    for (var x = 4.0; x < size.width - 4; x += 3) {
      canvas.drawRect(Rect.fromLTWH(x, y - 1.5, 1.6, 3), tooth);
    }
    paintZipperPull(canvas, Offset(size.width - 9, y));
  }

  @override
  bool shouldRepaint(covariant _HeaderPainter old) => old.kind != kind;
}

class _Preview {
  const _Preview(this.x, this.y, this.w, this.h, this.ok);
  final int x, y, w, h;
  final bool ok;
}

/// Grade de um bolso: forro quadriculado, itens arrastáveis e a prévia
/// verde/vermelha de onde o item vai cair.
class CompartmentGrid extends StatefulWidget {
  const CompartmentGrid({
    super.key,
    required this.bag,
    required this.comp,
    required this.cell,
    required this.onTap,
    required this.onDrop,
    this.lining = Maleta.lining,
    this.selectedId,
    this.flashId,
    this.onDragChanged,
  });

  final Bag bag;
  final Compartment comp;
  final double cell;
  final Color lining;
  final String? selectedId;
  final String? flashId;
  final ValueChanged<Item> onTap;
  final DropHandler onDrop;
  final ValueChanged<DragPayload?>? onDragChanged;

  @override
  State<CompartmentGrid> createState() => _CompartmentGridState();
}

class _CompartmentGridState extends State<CompartmentGrid> {
  final _areaKey = GlobalKey();
  _Preview? _preview;

  _Preview? _compute(DragTargetDetails<DragPayload> d) {
    final box = _areaKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    final local = box.globalToLocal(d.offset);
    final p = d.data;
    final x = (local.dx / widget.cell).round();
    final y = (local.dy / widget.cell).round();
    final ok = GridLogic.canPlace(widget.bag, widget.comp, x, y, p.w, p.h, exceptId: p.item.id);
    return _Preview(x, y, p.w, p.h, ok);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.comp;
    final cell = widget.cell;
    return DragTarget<DragPayload>(
      onWillAcceptWithDetails: (_) => true,
      onMove: (d) {
        final p = _compute(d);
        if (p?.x != _preview?.x || p?.y != _preview?.y || p?.w != _preview?.w || p?.ok != _preview?.ok) {
          setState(() => _preview = p);
        }
      },
      onLeave: (_) => setState(() => _preview = null),
      onAcceptWithDetails: (d) {
        final p = _compute(d);
        setState(() => _preview = null);
        if (p != null && p.ok && widget.onDrop(d.data.item, c.id, p.x, p.y, p.w, p.h)) {
          HapticFeedback.selectionClick();
        } else {
          HapticFeedback.heavyImpact();
        }
      },
      builder: (context, candidates, rejected) => SizedBox(
        key: _areaKey,
        width: c.cols * cell,
        height: c.rows * cell,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(child: CustomPaint(painter: _LiningPainter(c.cols, c.rows, cell, widget.lining))),
            for (final it in widget.bag.itemsIn(c.id))
              Positioned(
                key: ValueKey(it.id),
                left: it.x! * cell + 1,
                top: it.y! * cell + 1,
                child: _GridItem(
                  item: it,
                  cell: cell,
                  selected: it.id == widget.selectedId,
                  flash: it.id == widget.flashId,
                  onTap: () => widget.onTap(it),
                  onDragChanged: widget.onDragChanged,
                ),
              ),
            if (_preview != null)
              Positioned(
                left: _preview!.x * cell,
                top: _preview!.y * cell,
                child: IgnorePointer(
                  child: Container(
                    width: _preview!.w * cell,
                    height: _preview!.h * cell,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: (_preview!.ok ? Maleta.ok : Maleta.danger).withValues(alpha: .22),
                      border: Border.all(color: _preview!.ok ? Maleta.ok : Maleta.danger, width: 2),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GridItem extends StatelessWidget {
  const _GridItem({
    required this.item,
    required this.cell,
    required this.selected,
    required this.flash,
    required this.onTap,
    this.onDragChanged,
  });

  final Item item;
  final double cell;
  final bool selected;
  final bool flash;
  final VoidCallback onTap;
  final ValueChanged<DragPayload?>? onDragChanged;

  @override
  Widget build(BuildContext context) {
    final payload = DragPayload(item);
    final w = item.w * cell - 2, h = item.h * cell - 2;
    return Draggable<DragPayload>(
      data: payload,
      dragAnchorStrategy: childDragAnchorStrategy,
      feedback: DragFeedback(payload: payload, cell: cell),
      childWhenDragging: ItemTile(item: item, width: w, height: h, ghost: true),
      onDragStarted: () {
        HapticFeedback.lightImpact();
        onDragChanged?.call(payload);
      },
      onDragEnd: (_) => onDragChanged?.call(null),
      child: GestureDetector(
        onTap: onTap,
        child: ItemTile(item: item, width: w, height: h, selected: selected, flash: flash),
      ),
    );
  }
}

class _LiningPainter extends CustomPainter {
  const _LiningPainter(this.cols, this.rows, this.cell, this.color);
  final int cols, rows;
  final double cell;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = color);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -.4),
          radius: 1.1,
          colors: [Color(0x14ffffff), Color(0x40000000)],
        ).createShader(rect),
    );
    final line = Paint()
      ..color = Maleta.liningLine
      ..strokeWidth = 1;
    for (var c = 0; c <= cols; c++) {
      canvas.drawLine(Offset(c * cell, 0), Offset(c * cell, size.height), line);
    }
    for (var r = 0; r <= rows; r++) {
      canvas.drawLine(Offset(0, r * cell), Offset(size.width, r * cell), line);
    }
  }

  @override
  bool shouldRepaint(covariant _LiningPainter old) =>
      old.cols != cols || old.rows != rows || old.cell != cell || old.color != color;
}
