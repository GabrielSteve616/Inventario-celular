import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/inventory.dart';
import '../services/inventory_store.dart';
import '../theme/maleta_theme.dart';
import '../widgets/bag_layout.dart';
import '../widgets/bag_view.dart';
import '../widgets/item_tile.dart';
import '../widgets/pocket_pager.dart';
import 'bag_editor.dart';
import 'item_editor.dart';

/// A maleta aberta: arraste os itens para organizar, toque para ver opções.
class BagScreen extends StatefulWidget {
  const BagScreen({
    super.key,
    required this.store,
    required this.bagId,
    this.highlightId,
  });

  final InventoryStore store;
  final String bagId;

  /// Item a destacar ao abrir (vindo da busca).
  final String? highlightId;

  @override
  State<BagScreen> createState() => _BagScreenState();
}

class _BagScreenState extends State<BagScreen> {
  String? _selectedId;
  String? _flashId;
  DragPayload? _drag;
  Timer? _flashTimer;

  /// Bolso aberto (modo um bolso por vez) e se a mochila inteira está à mostra.
  int _page = 0;
  bool _overview = false;

  InventoryStore get store => widget.store;

  @override
  void initState() {
    super.initState();
    if (widget.highlightId != null) {
      _selectedId = widget.highlightId;
      final bag = store.bagById(widget.bagId);
      final item = bag?.itemById(widget.highlightId!);
      if (bag != null && item != null) _page = PocketPage.indexOf(PocketPage.of(bag), item.compId);
      _flash(widget.highlightId!);
    }
  }

  /// Abre o bolso onde o item está (depois de guardar, buscar ou mover).
  void _goTo(Bag bag, Item item) {
    if (!item.placed) return;
    setState(() => _page = PocketPage.indexOf(PocketPage.of(bag), item.compId));
  }

  @override
  void dispose() {
    _flashTimer?.cancel();
    super.dispose();
  }

  void _flash(String id) {
    _flashTimer?.cancel();
    setState(() => _flashId = id);
    _flashTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _flashId = null);
    });
  }

  void _say(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  /// Dedos na tela. O botão Girar é tocado com um segundo dedo, então só
  /// quando todos saem o arraste acabou de fato.
  int _pointers = 0;

  void _endDragSoon() {
    _pointers = (_pointers - 1).clamp(0, 10);
    if (_drag == null || _pointers > 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _drag != null) setState(() => _drag = null);
    });
  }

  void _toggleSelect(Item item) =>
      setState(() => _selectedId = _selectedId == item.id ? null : item.id);

  Future<void> _addItem(Bag bag) async {
    final d = await showItemEditor(context, bag: bag);
    if (d == null || !mounted) return;
    final item = store.addItem(bag, name: d.name, category: d.category, w: d.w, h: d.h, note: d.note, kind: d.kind);
    if (item.placed) {
      setState(() => _selectedId = item.id);
      _goTo(bag, item);
      _flash(item.id);
    } else {
      _say('Sem espaço: "${item.name}" ficou fora da bolsa.');
    }
  }

  Future<void> _editItem(Bag bag, Item item) async {
    final wasIn = item.placed;
    final d = await showItemEditor(context, item: item, bag: bag);
    if (d == null || !mounted) return;
    final stillIn = store.updateItem(
      bag,
      item,
      name: d.name,
      category: d.category,
      w: d.w,
      h: d.h,
      note: d.note,
      kind: d.kind,
      clearKind: d.kind == null,
    );
    if (wasIn && !stillIn) _say('Não coube com o novo tamanho; ficou fora da bolsa.');
  }

  void _rotate(Bag bag, Item item) {
    if (!store.rotateItem(bag, item)) _say('Não há espaço para girar este item.');
  }

  void _stashOrPlace(Bag bag, Item item) {
    if (item.placed) {
      store.stashItem(bag, item);
    } else if (store.placeFromStash(bag, item)) {
      _goTo(bag, item);
      _flash(item.id);
    } else {
      _say('Não há espaço livre para "${item.name}".');
    }
  }

  Future<void> _move(Bag bag, Item item) async {
    final others = store.bags.where((b) => b.id != bag.id).toList();
    if (others.isEmpty) {
      _say('Crie outra bolsa para poder mover itens.');
      return;
    }
    final target = await showDialog<Bag>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Mover "${item.name}" para'),
        children: [
          for (final b in others)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, b),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    const Icon(Icons.work_outline, color: Maleta.amber, size: 20),
                    const SizedBox(width: 12),
                    Expanded(child: Text(b.name)),
                    Text(
                      '${b.capacity - b.usedCells} livres',
                      style: const TextStyle(color: Maleta.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    if (target == null || !mounted) return;
    final ok = store.transferItem(bag, item, target);
    setState(() => _selectedId = null);
    _say(ok
        ? 'Movido para ${target.name}.'
        : 'Movido para ${target.name}, mas ficou fora da bolsa (sem espaço).');
  }

  Future<void> _delete(Bag bag, Item item) async {
    final yes = await _confirm('Excluir "${item.name}"?', 'O item será removido do inventário.', 'Excluir');
    if (!yes || !mounted) return;
    setState(() => _selectedId = null);
    store.deleteItem(bag, item);
  }

  void _pack(Bag bag) {
    if (bag.items.isEmpty) return;
    final left = store.autoPack(bag);
    _say(left == 0
        ? 'Bolsa organizada.'
        : 'Bolsa organizada. $left ${left == 1 ? 'item não coube' : 'itens não couberam'}.');
  }

  Future<void> _editBag(Bag bag) async {
    final r = await showBagEditor(context, bag: bag);
    if (r == null || !mounted) return;
    if (r.delete) {
      final yes = await _confirm(
        'Excluir "${bag.name}"?',
        'A bolsa e seus ${bag.items.length} itens serão apagados.',
        'Excluir bolsa',
      );
      if (!yes || !mounted) return;
      Navigator.pop(context);
      store.deleteBag(bag);
      return;
    }
    final d = r.draft!;
    final moved = store.updateBag(
      bag,
      name: d.name,
      edits: {
        for (final c in d.compartments)
          c.id: CompartmentEdit(name: c.name, cols: c.cols, rows: c.rows),
      },
    );
    if (moved > 0) {
      _say('$moved ${moved == 1 ? 'item foi' : 'itens foram'} para fora da bolsa.');
    }
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Maleta.danger),
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return r ?? false;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final bag = store.bagById(widget.bagId);
      if (bag == null) {
        return Scaffold(
          appBar: AppBar(),
          body: const Center(child: Text('Esta bolsa foi excluída.')),
        );
      }
      final selected = _selectedId == null ? null : bag.itemById(_selectedId!);
      final pages = PocketPage.of(bag);
      final canPage = pages.length > 1;
      final paged = canPage && !_overview;
      final page = _page.clamp(0, pages.length - 1);
      bool drop(Item item, String compId, int x, int y, int w, int h) {
        final ok = store.moveItem(bag, item, compId, x, y, w, h);
        if (ok) setState(() => _selectedId = item.id);
        return ok;
      }

      return Scaffold(
        appBar: AppBar(
          title: Text(bag.name),
          actions: [
            if (canPage)
              IconButton(
                key: const Key('toggleView'),
                tooltip: paged ? 'Ver a mochila inteira' : 'Ver um bolso por vez',
                icon: Icon(paged ? Icons.backpack_outlined : Icons.view_carousel_outlined),
                onPressed: () => setState(() => _overview = !_overview),
              ),
            IconButton(
              tooltip: 'Organizar automaticamente',
              icon: const Icon(Icons.auto_awesome_mosaic_outlined),
              onPressed: bag.items.isEmpty ? null : () => _pack(bag),
            ),
            IconButton(
              tooltip: 'Editar bolsa',
              icon: const Icon(Icons.tune),
              onPressed: () => _editBag(bag),
            ),
          ],
        ),
        // Se o bolso de origem sai da tela no meio do arraste, o Flutter não
        // avisa o fim do arraste; o dedo levantado limpa o estado.
        body: Listener(
          onPointerDown: (_) => _pointers++,
          onPointerUp: (_) => _endDragSoon(),
          onPointerCancel: (_) => _endDragSoon(),
          child: SafeArea(
          top: false,
          child: Column(
            children: [
              _CapacityBar(bag: bag),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final Widget view;
                    if (paged) {
                      view = PocketPager(
                        bag: bag,
                        pages: pages,
                        page: page,
                        onPage: (i) => setState(() => _page = i),
                        onOverview: () => setState(() => _overview = true),
                        selectedId: _selectedId,
                        flashId: _flashId,
                        onTap: _toggleSelect,
                        onDrop: drop,
                        onDragChanged: (p) => setState(() => _drag = p),
                        dragging: _drag != null,
                      );
                    } else {
                      final cell = BagLayout.fitCell(bag, Size(c.maxWidth - 24, c.maxHeight - 8));
                      view = Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: BagView(
                            bag: bag,
                            layout: BagLayout.compute(bag, cell),
                            selectedId: _selectedId,
                            flashId: _flashId,
                            onTap: _toggleSelect,
                            onDrop: drop,
                            onDragChanged: (p) => setState(() => _drag = p),
                          ),
                        ),
                      );
                    }
                    return Stack(
                      children: [
                        Positioned.fill(child: view),
                        if (_drag != null)
                          Positioned(
                            bottom: paged ? 18 : 0,
                            left: 0,
                            right: 0,
                            child: Center(child: _RotateWhileDragging(payload: _drag!)),
                          ),
                        if (bag.items.isEmpty)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(32),
                              child: Text(
                                'Bolsa vazia.\nToque em "Guardar item" para começar.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Maleta.muted),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
              if (selected == null && bag.items.isNotEmpty) _Hint(paged: paged),
              _Stash(
                bag: bag,
                cell: BagLayout.fitCell(bag, Size(MediaQuery.sizeOf(context).width - 24, MediaQuery.sizeOf(context).height * .62)),
                selectedId: _selectedId,
                onTap: _toggleSelect,
                onAdd: () => _addItem(bag),
                onStash: (item) => store.stashItem(bag, item),
                onDragChanged: (p) => setState(() => _drag = p),
              ),
            ],
          ),
        ),
        ),
        bottomNavigationBar: selected == null
            ? null
            : _SelectionBar(
                item: selected,
                location: bag.describe(selected),
                onClose: () => setState(() => _selectedId = null),
                onRotate: () => _rotate(bag, selected),
                onEdit: () => _editItem(bag, selected),
                onStashOrPlace: () => _stashOrPlace(bag, selected),
                onMove: () => _move(bag, selected),
                onDelete: () => _delete(bag, selected),
              ),
      );
    },
  );
}

class _CapacityBar extends StatelessWidget {
  const _CapacityBar({required this.bag});
  final Bag bag;

  @override
  Widget build(BuildContext context) {
    final full = bag.fill >= 1;
    final out = bag.stashedItems.length;
    final free = bag.capacity - bag.usedCells;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      child: Column(
        children: [
          Row(
            children: [
              _Stat(
                icon: Icons.pie_chart_outline,
                value: '${(bag.fill * 100).round()}%',
                label: 'ocupada',
                color: full ? Maleta.danger : Maleta.amber,
              ),
              _Stat(icon: Icons.grid_view, value: '$free', label: free == 1 ? 'espaço livre' : 'espaços livres'),
              _Stat(icon: Icons.inventory_2_outlined, value: '${bag.items.length}', label: bag.items.length == 1 ? 'item' : 'itens'),
              if (out > 0) _Stat(icon: Icons.outbox_outlined, value: '$out', label: 'fora', color: Maleta.danger),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: bag.fill.clamp(0, 1).toDouble(),
              minHeight: 5,
              color: full ? Maleta.danger : Maleta.amber,
              backgroundColor: Maleta.panelHigh,
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.value, required this.label, this.color = Maleta.text});
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Row(
      children: [
        Icon(icon, size: 18, color: color == Maleta.text ? Maleta.muted : color),
        const SizedBox(width: 6),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  height: 1.1,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Maleta.muted, fontSize: 11, height: 1.2),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Dica de uso discreta, embaixo da bolsa.
class _Hint extends StatelessWidget {
  const _Hint({required this.paged});
  final bool paged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.touch_app_outlined, size: 15, color: Maleta.muted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            paged
                ? 'Arraste um item até a seta para levar a outro bolso'
                : 'Toque num item para ver opções · arraste para mover',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Maleta.muted, fontSize: 12),
          ),
        ),
      ],
    ),
  );
}

/// Botão que aparece durante o arraste: toque com outro dedo para girar.
class _RotateWhileDragging extends StatelessWidget {
  const _RotateWhileDragging({required this.payload});
  final DragPayload payload;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: () => payload.rotated.value = !payload.rotated.value,
    icon: const Icon(Icons.rotate_90_degrees_cw),
    label: const Text('Girar'),
  );
}

/// Faixa "Fora da bolsa": itens sem lugar. Solte um item aqui para tirá-lo.
class _Stash extends StatelessWidget {
  const _Stash({
    required this.bag,
    required this.cell,
    required this.selectedId,
    required this.onTap,
    required this.onAdd,
    required this.onStash,
    required this.onDragChanged,
  });

  final Bag bag;
  final double cell;
  final String? selectedId;
  final ValueChanged<Item> onTap;
  final VoidCallback onAdd;
  final ValueChanged<Item> onStash;
  final ValueChanged<DragPayload?> onDragChanged;

  @override
  Widget build(BuildContext context) {
    final items = bag.stashedItems.toList();
    final unit = math.min(cell, 30.0);
    return DragTarget<DragPayload>(
      onWillAcceptWithDetails: (d) => d.data.item.placed,
      onAcceptWithDetails: (d) => onStash(d.data.item),
      builder: (context, candidates, rejected) {
        final over = candidates.isNotEmpty;
        final add = FilledButton.icon(
          key: const Key('addItem'),
          onPressed: onAdd,
          style: FilledButton.styleFrom(minimumSize: const Size(0, 46)),
          icon: const Icon(Icons.add, size: 20),
          label: const Text('Guardar item'),
        );
        if (items.isEmpty) {
          // Vazia: uma linha só, com a área de soltar e o botão de guardar.
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: over ? const Color(0xff2e2618) : Maleta.panel,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: over ? Maleta.amber : Maleta.border),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.outbox_outlined, size: 18, color: over ? Maleta.amber : Maleta.muted),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            over ? 'Solte para tirar da bolsa' : 'Solte aqui para tirar da bolsa',
                            maxLines: 2,
                            style: TextStyle(color: over ? Maleta.amber : Maleta.muted, fontSize: 12, height: 1.2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                add,
              ],
            ),
          );
        }
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 10),
          decoration: BoxDecoration(
            color: over ? const Color(0xff2e2618) : Maleta.panel,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: over ? Maleta.amber : Maleta.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'FORA DA BOLSA · ${items.length}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Maleta.muted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  add,
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 64,
                child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: items.length,
                        separatorBuilder: (context, i) => const SizedBox(width: 8),
                        itemBuilder: (context, i) => Center(
                          child: _StashItem(
                            item: items[i],
                            unit: unit,
                            cell: cell,
                            selected: items[i].id == selectedId,
                            onTap: () => onTap(items[i]),
                            onDragChanged: onDragChanged,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StashItem extends StatelessWidget {
  const _StashItem({
    required this.item,
    required this.unit,
    required this.cell,
    required this.selected,
    required this.onTap,
    required this.onDragChanged,
  });

  final Item item;
  final double unit;
  final double cell;
  final bool selected;
  final VoidCallback onTap;
  final ValueChanged<DragPayload?> onDragChanged;

  @override
  Widget build(BuildContext context) {
    final scale = math.min(1.0, 60 / (item.h * unit));
    final w = math.max(item.w * unit * scale, 56.0), h = item.h * unit * scale;
    final payload = DragPayload(item);
    return Draggable<DragPayload>(
      data: payload,
      dragAnchorStrategy: (draggable, context, position) =>
          Offset(payload.w * cell / 2, payload.h * cell / 2),
      feedback: DragFeedback(payload: payload, cell: cell),
      childWhenDragging: ItemTile(item: item, width: w, height: h, ghost: true),
      onDragStarted: () => onDragChanged(payload),
      onDragEnd: (_) => onDragChanged(null),
      child: GestureDetector(
        onTap: onTap,
        child: ItemTile(item: item, width: w, height: h, selected: selected),
      ),
    );
  }
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.item,
    required this.location,
    required this.onClose,
    required this.onRotate,
    required this.onEdit,
    required this.onStashOrPlace,
    required this.onMove,
    required this.onDelete,
  });

  final Item item;
  final String location;
  final VoidCallback onClose, onRotate, onEdit, onStashOrPlace, onMove, onDelete;

  @override
  Widget build(BuildContext context) {
    final cat = ItemCategory.byId(item.category);
    return Material(
      color: Maleta.panel,
      child: SafeArea(
        top: false,
        child: Container(
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: Maleta.border))),
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ItemTile(item: item, width: 46, height: 46, showLabel: false),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                        const SizedBox(height: 1),
                        Row(
                          children: [
                            Icon(
                              item.placed ? Icons.place_outlined : Icons.outbox_outlined,
                              size: 14,
                              color: item.placed ? Maleta.amber : Maleta.danger,
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: item.placed ? Maleta.amber : Maleta.danger, fontSize: 12.5),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          [cat.label, '${item.w}×${item.h} quadrados', if (item.note.isNotEmpty) item.note].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Maleta.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(tooltip: 'Fechar', onPressed: onClose, icon: const Icon(Icons.close)),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  _Action(icon: Icons.rotate_90_degrees_cw, label: 'Girar', onTap: onRotate),
                  _Action(icon: Icons.edit_outlined, label: 'Editar', onTap: onEdit),
                  _Action(
                    icon: item.placed ? Icons.outbox_outlined : Icons.move_to_inbox_outlined,
                    label: item.placed ? 'Tirar' : 'Guardar',
                    onTap: onStashOrPlace,
                  ),
                  _Action(icon: Icons.swap_horiz, label: 'Mover', onTap: onMove),
                  _Action(icon: Icons.delete_outline, label: 'Excluir', onTap: onDelete, danger: true),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap, this.danger = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? Maleta.danger : Maleta.text;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 3),
              Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
