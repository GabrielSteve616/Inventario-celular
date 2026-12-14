import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/inventory.dart';
import '../models/item_catalog.dart';
import '../theme/maleta_theme.dart';
import '../widgets/item_tile.dart';

class ItemDraft {
  const ItemDraft({
    required this.name,
    required this.category,
    required this.w,
    required this.h,
    required this.note,
    this.kind,
  });
  final String name;
  final String category;
  final int w;
  final int h;
  final String note;

  /// Desenho do catálogo; nulo para item personalizado.
  final String? kind;
}

/// Abre o formulário de item. A [bag] é usada para impedir um item
/// maior que todos os bolsos.
Future<ItemDraft?> showItemEditor(BuildContext context, {Item? item, required Bag bag}) =>
    showModalBottomSheet<ItemDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => ItemEditor(item: item, bag: bag),
    );

class ItemEditor extends StatefulWidget {
  const ItemEditor({super.key, this.item, required this.bag});
  final Item? item;
  final Bag bag;

  @override
  State<ItemEditor> createState() => _ItemEditorState();
}

class _ItemEditorState extends State<ItemEditor> {
  late final _name = TextEditingController(text: widget.item?.name ?? '');
  late final _note = TextEditingController(text: widget.item?.note ?? '');
  late String _category = widget.item?.category ?? 'outros';
  late int _w = widget.item?.w ?? 1;
  late int _h = widget.item?.h ?? 1;
  late String? _kind = widget.item?.kind;
  String? _error;

  static const _presets = <(String, int, int)>[
    ('Pequeno', 1, 1),
    ('Comprido', 1, 3),
    ('Médio', 2, 2),
    ('Largo', 3, 2),
    ('Grande', 4, 3),
  ];

  int get _maxSide => math.min(
    Limits.maxItemSide,
    widget.bag.compartments.fold(1, (a, c) => math.max(a, math.max(c.cols, c.rows))),
  );

  bool get _fitsSomewhere => widget.bag.compartments.any(
    (c) => (_w <= c.cols && _h <= c.rows) || (_h <= c.cols && _w <= c.rows),
  );

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  void _pick(ItemPreset p) => setState(() {
    _kind = p.kind;
    _name.text = p.name;
    _category = p.category;
    _w = p.w;
    _h = p.h;
    _error = null;
  });

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Dê um nome ao item.');
      return;
    }
    if (!_fitsSomewhere) {
      setState(() => _error = 'Esse tamanho ($_w×$_h) é maior que todos os bolsos desta bolsa.');
      return;
    }
    Navigator.pop(
      context,
      ItemDraft(name: name, category: _category, w: _w, h: _h, note: _note.text.trim(), kind: _kind),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.item != null;
    final preview = Item(id: 'preview', name: _name.text, category: _category, kind: _kind, w: _w, h: _h);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(editing ? 'Editar item' : 'Guardar item', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 14),
            const _Label('Itens prontos'),
            SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: ItemPreset.all.length + 1,
                separatorBuilder: (context, i) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  if (i == ItemPreset.all.length) {
                    return _PresetCard(
                      key: const Key('preset-custom'),
                      label: 'Personalizado',
                      selected: _kind == null,
                      onTap: () => setState(() => _kind = null),
                      child: const Icon(Icons.edit_note, color: Maleta.muted, size: 34),
                    );
                  }
                  final p = ItemPreset.all[i];
                  final item = Item(id: p.kind, name: p.name, category: p.category, kind: p.kind, w: p.w, h: p.h);
                  final unit = 52 / math.max(p.w, p.h);
                  return _PresetCard(
                    key: Key('preset-${p.kind}'),
                    label: p.name,
                    size: '${p.w}×${p.h}',
                    selected: _kind == p.kind,
                    onTap: () => _pick(p),
                    child: ItemTile(item: item, width: p.w * unit, height: p.h * unit),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('itemName'),
              controller: _name,
              autofocus: false,
              maxLength: Limits.maxName,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nome',
                hintText: 'Ex.: Carregador do celular',
                counterText: '',
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 16),
            const _Label('Categoria'),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final c in ItemCategory.all)
                  ChoiceChip(
                    selected: c.id == _category,
                    showCheckmark: false,
                    avatar: Icon(c.icon, size: 16, color: c.color),
                    label: Text(c.label),
                    onSelected: (_) => setState(() => _category = c.id),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const _Label('Tamanho na bolsa (em quadrados)'),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (label, w, h) in _presets)
                  ChoiceChip(
                    selected: _w == w && _h == h,
                    showCheckmark: false,
                    label: Text('$label $w×$h'),
                    onSelected: (_) => setState(() {
                      _w = w;
                      _h = h;
                      _error = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      _Stepper(
                        label: 'Largura',
                        value: _w,
                        max: _maxSide,
                        onChanged: (v) => setState(() {
                          _w = v;
                          _error = null;
                        }),
                      ),
                      const SizedBox(height: 8),
                      _Stepper(
                        label: 'Altura',
                        value: _h,
                        max: _maxSide,
                        onChanged: (v) => setState(() {
                          _h = v;
                          _error = null;
                        }),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                _ShapePreview(item: preview),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _note,
              maxLength: Limits.maxNote,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Observação (opcional)',
                hintText: 'Ex.: vai no bolso de dentro',
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_error!, style: const TextStyle(color: Maleta.danger)),
              ),
            const SizedBox(height: 4),
            FilledButton.icon(
              key: const Key('saveItem'),
              onPressed: _save,
              icon: Icon(editing ? Icons.check : Icons.inventory_2),
              label: Text(editing ? 'Salvar' : 'Guardar na bolsa'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PresetCard extends StatelessWidget {
  const _PresetCard({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
    this.size,
  });
  final String label;
  final String? size;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: Container(
      width: 88,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: selected ? const Color(0xff3a2f1a) : Maleta.panelHigh,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: selected ? Maleta.amber : Maleta.border, width: selected ? 1.5 : 1),
      ),
      child: Column(
        children: [
          SizedBox(height: 56, child: Center(child: child)),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10.5, height: 1.1, fontWeight: FontWeight.w600),
          ),
          if (size != null)
            Text(size!, style: const TextStyle(fontSize: 10, color: Maleta.muted)),
        ],
      ),
    ),
  );
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text.toUpperCase(),
      style: const TextStyle(color: Maleta.muted, fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 1),
    ),
  );
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.label, required this.value, required this.max, required this.onChanged});
  final String label;
  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: Maleta.panelHigh,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: Maleta.border),
    ),
    child: Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(color: Maleta.muted))),
        IconButton(
          tooltip: 'Diminuir $label',
          onPressed: value > 1 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 22,
          child: Text('$value', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        ),
        IconButton(
          tooltip: 'Aumentar $label',
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add),
        ),
      ],
    ),
  );
}

/// Como o item vai ficar na grade, com o desenho e os quadrados.
class _ShapePreview extends StatelessWidget {
  const _ShapePreview({required this.item});
  final Item item;

  @override
  Widget build(BuildContext context) {
    const box = 96.0;
    final cell = box / math.max(4, math.max(item.w, item.h));
    return Container(
      width: box + 8,
      height: box + 8,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Maleta.lining, borderRadius: BorderRadius.circular(6)),
      child: Center(child: ItemTile(item: item, width: item.w * cell, height: item.h * cell)),
    );
  }
}
