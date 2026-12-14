import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/inventory.dart';
import '../theme/maleta_theme.dart';
import 'bag_layout.dart';
import 'bag_preview.dart';
import 'bag_view.dart';

/// Uma "página" da bolsa: um bolso grande sozinho ou um par de bolsos
/// pequenos (os dois da frente, os dois laterais).
class PocketPage {
  const PocketPage(this.tab, this.comps);

  /// Nome curto da aba (Principal, Superior, Frente, Laterais).
  final String tab;
  final List<Compartment> comps;

  String get title => comps.length == 1 ? comps.single.name : comps.map((c) => c.name).join(' · ');

  bool contains(String? compId) => comps.any((c) => c.id == compId);

  /// Ordem das páginas: o maior primeiro (principal), depois o médio
  /// (bolso superior), os dois bolsos da frente e os dois laterais.
  static List<PocketPage> of(Bag bag) {
    List<Compartment> kind(String k) => bag.compartments.where((c) => c.kind == k).toList();
    final pages = <PocketPage>[
      for (final c in kind(PocketKind.base)) PocketPage('Principal', [c]),
      for (final c in kind(PocketKind.zipper)) PocketPage('Superior', [c]),
    ];
    final fronts = kind(PocketKind.front), sides = kind(PocketKind.side);
    if (fronts.isNotEmpty) pages.add(PocketPage('Frente', fronts));
    if (sides.isNotEmpty) pages.add(PocketPage('Laterais', sides));
    return pages;
  }

  static int indexOf(List<PocketPage> pages, String? compId) {
    final i = pages.indexWhere((p) => p.contains(compId));
    return i < 0 ? 0 : i;
  }
}

/// Mostra um bolso (ou par de bolsos) por vez, com setas, abas e a
/// miniatura da mochila marcando onde você está. Arrastar um item até uma
/// seta e segurar troca de bolso para soltá-lo lá.
class PocketPager extends StatelessWidget {
  const PocketPager({
    super.key,
    required this.bag,
    required this.pages,
    required this.page,
    required this.onPage,
    required this.onTap,
    required this.onDrop,
    required this.onOverview,
    this.selectedId,
    this.flashId,
    this.onDragChanged,
    this.dragging = false,
  });

  final Bag bag;
  final List<PocketPage> pages;
  final int page;
  final ValueChanged<int> onPage;
  final ValueChanged<Item> onTap;
  final DropHandler onDrop;
  final VoidCallback onOverview;
  final String? selectedId;
  final String? flashId;
  final ValueChanged<DragPayload?>? onDragChanged;
  final bool dragging;

  static const _arrow = 42.0;

  @override
  Widget build(BuildContext context) {
    final current = pages[page];
    final style = BagStyle.of(bag.style);
    final hasPrev = page > 0, hasNext = page < pages.length - 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
      child: Column(
        children: [
          // abas com o nome de cada bolso
          SizedBox(
            height: 40,
            child: Row(
              children: [
                Semantics(
                  button: true,
                  label: 'Ver a mochila inteira',
                  child: GestureDetector(
                    key: const Key('miniMap'),
                    onTap: onOverview,
                    child: SizedBox(
                      width: 34,
                      height: 40,
                      child: BagPreview(bag: bag, width: 34, height: 40, highlight: {for (final c in current.comps) c.id}),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                for (var i = 0; i < pages.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(child: _Tab(key: Key('tab-$i'), label: pages[i].tab, selected: i == page, onTap: () => onPage(i))),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v < -250 && hasNext) onPage(page + 1);
                if (v > 250 && hasPrev) onPage(page - 1);
              },
              child: Row(
                children: [
                  _Arrow(
                    key: const Key('prevPocket'),
                    icon: Icons.chevron_left,
                    label: hasPrev ? pages[page - 1].tab : null,
                    dragging: dragging,
                    onPressed: hasPrev ? () => onPage(page - 1) : null,
                  ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: _PageBody(
                        key: ValueKey('page-$page'),
                        bag: bag,
                        page: current,
                        style: style,
                        selectedId: selectedId,
                        flashId: flashId,
                        onTap: onTap,
                        onDrop: onDrop,
                        onDragChanged: onDragChanged,
                      ),
                    ),
                  ),
                  _Arrow(
                    key: const Key('nextPocket'),
                    icon: Icons.chevron_right,
                    label: hasNext ? pages[page + 1].tab : null,
                    dragging: dragging,
                    onPressed: hasNext ? () => onPage(page + 1) : null,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          // pontinhos de posição
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < pages.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == page ? 18 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i == page ? Maleta.amber : Maleta.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({super.key, required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? const Color(0xff3a2e18) : Maleta.panel,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(9),
      side: BorderSide(color: selected ? Maleta.amber : Maleta.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Maleta.amber : Maleta.text,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Seta lateral. Também é um alvo de arraste: segurar um item em cima
/// dela por meio segundo troca de bolso.
class _Arrow extends StatefulWidget {
  const _Arrow({super.key, required this.icon, required this.onPressed, required this.dragging, this.label});
  final IconData icon;
  final VoidCallback? onPressed;
  final bool dragging;
  final String? label;

  @override
  State<_Arrow> createState() => _ArrowState();
}

class _ArrowState extends State<_Arrow> {
  Timer? _hold;

  void _cancel() {
    _hold?.cancel();
    _hold = null;
  }

  @override
  void dispose() {
    _cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return DragTarget<DragPayload>(
      onWillAcceptWithDetails: (_) {
        if (enabled && _hold == null) {
          _hold = Timer(const Duration(milliseconds: 500), () {
            _hold = null;
            HapticFeedback.selectionClick();
            widget.onPressed?.call();
          });
        }
        return enabled;
      },
      onLeave: (_) => _cancel(),
      onAcceptWithDetails: (_) => _cancel(),
      builder: (context, candidates, rejected) {
        final over = candidates.isNotEmpty;
        final hot = enabled && (over || widget.dragging);
        return SizedBox(
          width: PocketPager._arrow,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 38,
                height: over ? 80 : 64,
                decoration: BoxDecoration(
                  color: over ? Maleta.amber : (hot ? const Color(0xff3a2e18) : Maleta.panel),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: enabled ? (hot ? Maleta.amber : Maleta.border) : Colors.transparent),
                ),
                child: IconButton(
                  tooltip: widget.label == null ? null : 'Ir para ${widget.label}',
                  padding: EdgeInsets.zero,
                  onPressed: widget.onPressed,
                  icon: Icon(
                    widget.icon,
                    size: 30,
                    color: !enabled ? Maleta.border : (over ? Maleta.amberInk : Maleta.text),
                  ),
                ),
              ),
              if (widget.label != null) ...[
                const SizedBox(height: 4),
                Text(
                  widget.label!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: hot ? Maleta.amber : Maleta.muted, fontSize: 9.5),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// O(s) bolso(s) da página, no maior tamanho que couber, sobre um fundo
/// do tecido da mochila.
class _PageBody extends StatelessWidget {
  const _PageBody({
    super.key,
    required this.bag,
    required this.page,
    required this.style,
    required this.onTap,
    required this.onDrop,
    this.selectedId,
    this.flashId,
    this.onDragChanged,
  });

  final Bag bag;
  final PocketPage page;
  final BagStyle style;
  final String? selectedId;
  final String? flashId;
  final ValueChanged<Item> onTap;
  final DropHandler onDrop;
  final ValueChanged<DragPayload?>? onDragChanged;

  static const _inset = 10.0;
  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final comps = page.comps;
      final fixedW = comps.length * (BagLayout.pad * 2 + BagLayout.border * 2) + _gap * (comps.length - 1) + _inset * 2;
      const fixedH = BagLayout.pad * 2 + BagLayout.header + BagLayout.border * 2 + _inset * 2;
      final cols = comps.fold(0, (s, c) => s + c.cols);
      final rows = comps.fold(0, (s, c) => math.max(s, c.rows));
      final cell = math.max(
        16.0,
        math.min(72.0, math.min((box.maxWidth - fixedW) / cols, (box.maxHeight - fixedH) / rows)).floorToDouble(),
      );
      return Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            padding: const EdgeInsets.all(_inset),
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-.4, -.8),
                radius: 1.4,
                colors: [style.highlight, style.base],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.black.withValues(alpha: .6), width: 1.5),
              boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 14, offset: Offset(0, 6))],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < comps.length; i++) ...[
                  if (i > 0) const SizedBox(width: _gap),
                  SizedBox.fromSize(
                    size: BagLayout.panelSize(comps[i], cell),
                    child: CompartmentPanel(
                      key: ValueKey('panel-${comps[i].id}'),
                      bag: bag,
                      comp: comps[i],
                      cell: cell,
                      style: style,
                      selectedId: selectedId,
                      flashId: flashId,
                      onTap: onTap,
                      onDrop: onDrop,
                      onDragChanged: onDragChanged,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}
