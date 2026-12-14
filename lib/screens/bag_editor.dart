import 'package:material_ui/material_ui.dart';

import '../models/inventory.dart';
import '../theme/maleta_theme.dart';
import '../widgets/bag_preview.dart';

class BagDraft {
  const BagDraft({required this.name, required this.compartments, this.layout = BagLayoutKind.bagaggio});
  final String name;

  /// Modelo escolhido ao criar (mochila Bagaggio ou maleta).
  final String layout;

  /// Cópias editadas dos compartimentos (mesmos ids da bolsa).
  final List<Compartment> compartments;
}

/// Resultado do formulário: salvar com [draft] ou excluir a bolsa.
class BagEditResult {
  const BagEditResult.save(BagDraft this.draft) : delete = false;
  const BagEditResult.delete() : draft = null, delete = true;
  final BagDraft? draft;
  final bool delete;
}

Future<BagEditResult?> showBagEditor(BuildContext context, {Bag? bag}) => Navigator.push<BagEditResult>(
  context,
  MaterialPageRoute(fullscreenDialog: true, builder: (_) => BagEditor(bag: bag)),
);

/// Formulário da bolsa: nome, modelo (só ao criar) e tamanho de cada bolso.
class BagEditor extends StatefulWidget {
  const BagEditor({super.key, this.bag});
  final Bag? bag;

  @override
  State<BagEditor> createState() => _BagEditorState();
}

class _BagEditorState extends State<BagEditor> {
  late final _name = TextEditingController(text: widget.bag?.name ?? '');
  late String _layout = widget.bag?.layout ?? BagLayoutKind.bagaggio;
  late List<Compartment> _comps = _copy(widget.bag?.compartments ?? BagLayoutKind.defaults(_layout));
  String? _error;

  static List<Compartment> _copy(List<Compartment> src) => [
    for (final c in src) Compartment(id: c.id, name: c.name, kind: c.kind, cols: c.cols, rows: c.rows),
  ];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Dê um nome à bolsa.');
      return;
    }
    Navigator.pop(
      context,
      BagEditResult.save(BagDraft(name: name, layout: _layout, compartments: _comps)),
    );
  }

  void _setLayout(String layout) => setState(() {
    _layout = layout;
    _comps = BagLayoutKind.defaults(layout);
  });

  @override
  Widget build(BuildContext context) {
    final editing = widget.bag != null;
    final preview = Bag(
      id: 'preview',
      name: '',
      layout: _layout,
      compartments: _comps,
      items: [
        for (final i in widget.bag?.placedItems ?? const <Item>[])
          if (_comps.any((c) => c.id == i.compId && i.x! + i.w <= c.cols && i.y! + i.h <= c.rows)) i,
      ],
    );
    final total = _comps.fold(0, (s, c) => s + c.capacity);
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Editar bolsa' : 'Nova bolsa'),
        actions: [
          if (editing)
            IconButton(
              tooltip: 'Excluir bolsa',
              icon: const Icon(Icons.delete_outline, color: Maleta.danger),
              onPressed: () => Navigator.pop(context, const BagEditResult.delete()),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(key: const Key('saveBag'), onPressed: _save, child: const Text('Salvar')),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          TextField(
            key: const Key('bagName'),
            controller: _name,
            autofocus: !editing,
            maxLength: 30,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Nome da bolsa',
              hintText: _layout == BagLayoutKind.maleta ? 'Ex.: Maleta de viagem' : 'Ex.: Mochila Bagaggio',
              counterText: '',
              errorText: _error,
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 16),
          if (!editing) ...[
            const Text('Modelo', style: TextStyle(color: Maleta.muted)),
            const SizedBox(height: 6),
            Row(
              children: [
                for (final l in BagLayoutKind.all) ...[
                  if (l != BagLayoutKind.all.first) const SizedBox(width: 10),
                  Expanded(
                    child: _ModelCard(
                      key: Key('model-$l'),
                      layout: l,
                      selected: l == _layout,
                      onTap: () => _setLayout(l),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
          ],
          if (_layout == BagLayoutKind.maleta) ...[
            const Text('Maleta de inventário', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text(
              'Maleta de couro com fechos de metal e um interior quadriculado grande. '
              'Ajuste o tamanho da grade abaixo.',
              style: TextStyle(color: Maleta.muted, fontSize: 12.5),
            ),
          ] else ...[
            const Text(BagSpec.title, style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text(
              'Compartimento principal com zíper, bolso superior frontal, 2 bolsos frontais com zíper '
              'e contorno claro e 2 bolsos laterais abertos para garrafa.',
              style: TextStyle(color: Maleta.muted, fontSize: 12.5),
            ),
          ],
          const SizedBox(height: 10),
          if (_layout == BagLayoutKind.bagaggio)
          Container(
            key: const Key('bagSpec'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Maleta.panelHigh,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Maleta.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Ficha técnica', style: TextStyle(color: Maleta.muted, fontSize: 12, letterSpacing: .8)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 14,
                  runSpacing: 4,
                  children: [for (final l in BagSpec.lines) Text(l, style: const TextStyle(fontSize: 13))],
                ),
                const SizedBox(height: 8),
                Text(
                  '${BagSpec.cellLabel} — a largura de 32 cm são as 6 colunas do compartimento principal.',
                  style: const TextStyle(color: Maleta.amber, fontSize: 12.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Center(child: BagPreview(bag: preview, width: 200, height: 210)),
          const SizedBox(height: 4),
          Center(
            child: Text(
              '$total espaços no total',
              style: const TextStyle(color: Maleta.muted, fontFeatures: [FontFeature.tabularFigures()]),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Bolsos (colunas × linhas)', style: TextStyle(color: Maleta.muted)),
          const SizedBox(height: 6),
          for (final c in _comps)
            _CompartmentRow(
              key: ValueKey('comp-${c.id}'),
              comp: c,
              onChanged: () => setState(() {}),
            ),
          if (editing && widget.bag!.placedItems.isNotEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                'Se um bolso ficar menor, os itens que não couberem vão para "Fora da bolsa".',
                style: TextStyle(color: Maleta.muted, fontSize: 12.5),
              ),
            ),
        ],
      ),
    );
  }
}

/// Cartão de escolha do modelo, com a miniatura vazia do modelo.
class _ModelCard extends StatelessWidget {
  const _ModelCard({super.key, required this.layout, required this.selected, required this.onTap});
  final String layout;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? const Color(0xff2e2618) : Maleta.panelHigh,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: selected ? Maleta.amber : Maleta.border, width: selected ? 1.6 : 1),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
        child: Column(
          children: [
            BagPreview(bag: Bag(id: 'm', name: '', layout: layout), width: 110, height: 80),
            const SizedBox(height: 8),
            Text(
              BagLayoutKind.label(layout),
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w700, color: selected ? Maleta.amber : Maleta.text),
            ),
          ],
        ),
      ),
    ),
  );
}

class _CompartmentRow extends StatelessWidget {
  const _CompartmentRow({super.key, required this.comp, required this.onChanged});
  final Compartment comp;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: TextFormField(
            initialValue: comp.name,
            maxLength: 24,
            decoration: const InputDecoration(
              isDense: true,
              counterText: '',
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            ),
            onChanged: (v) {
              if (v.trim().isNotEmpty) comp.name = v.trim();
            },
          ),
        ),
        const SizedBox(width: 8),
        _MiniStepper(
          value: comp.cols,
          label: 'colunas de ${comp.name}',
          onChanged: (v) {
            comp.cols = v;
            onChanged();
          },
        ),
        const Text('×', style: TextStyle(color: Maleta.muted)),
        _MiniStepper(
          value: comp.rows,
          label: 'linhas de ${comp.name}',
          onChanged: (v) {
            comp.rows = v;
            onChanged();
          },
        ),
      ],
    ),
  );
}

class _MiniStepper extends StatelessWidget {
  const _MiniStepper({required this.value, required this.label, required this.onChanged});
  final int value;
  final String label;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        tooltip: 'Menos $label',
        visualDensity: VisualDensity.compact,
        onPressed: value > Limits.minSide ? () => onChanged(value - 1) : null,
        icon: const Icon(Icons.remove, size: 18),
      ),
      SizedBox(
        width: 18,
        child: Text('$value', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      IconButton(
        tooltip: 'Mais $label',
        visualDensity: VisualDensity.compact,
        onPressed: value < Limits.maxSide ? () => onChanged(value + 1) : null,
        icon: const Icon(Icons.add, size: 18),
      ),
    ],
  );
}
