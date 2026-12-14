import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/inventory.dart';
import '../services/inventory_store.dart';
import '../theme/maleta_theme.dart';
import '../widgets/bag_preview.dart';
import 'bag_editor.dart';
import 'bag_screen.dart';
import 'search_screen.dart';

/// Tela inicial: todas as bolsas, busca e backup.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.store, this.startupError});
  final InventoryStore store;
  final String? startupError;

  void _open(BuildContext context, Bag bag) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => BagScreen(store: store, bagId: bag.id)),
  );

  Future<void> _newBag(BuildContext context) async {
    final r = await showBagEditor(context);
    final d = r?.draft;
    if (d == null || !context.mounted) return;
    final bag = store.addBag(d.name, layout: d.layout, compartments: d.compartments);
    _open(context, bag);
  }

  void _say(BuildContext context, String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _export(BuildContext context) async {
    final now = DateTime.now();
    final stamp =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    try {
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Salvar backup da Maleta',
        fileName: 'maleta-backup-$stamp.json',
        type: FileType.custom,
        allowedExtensions: const ['json'],
        bytes: utf8.encode(store.exportJson()),
      );
      if (path != null && context.mounted) _say(context, 'Backup salvo.');
    } catch (e) {
      if (context.mounted) _say(context, 'Não foi possível salvar o backup: $e');
    }
  }

  Future<void> _import(BuildContext context) async {
    try {
      final picked = await FilePicker.platform.pickFiles(
        dialogTitle: 'Escolha o backup da Maleta',
        type: FileType.custom,
        allowedExtensions: const ['json'],
        withData: true,
      );
      final file = picked?.files.single;
      if (file == null) return;
      final bytes = file.bytes ?? (file.path != null ? await File(file.path!).readAsBytes() : null);
      if (bytes == null) throw const FormatException('Não foi possível ler o arquivo.');
      final text = utf8.decode(bytes);
      final restored = InventoryStore.decode(text); // valida antes de perguntar
      if (!context.mounted) return;
      final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Restaurar backup?'),
          content: Text(
            'O backup tem ${restored.length} ${restored.length == 1 ? 'bolsa' : 'bolsas'}. '
            'As bolsas atuais deste aparelho serão substituídas.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Restaurar')),
          ],
        ),
      );
      if (yes != true || !context.mounted) return;
      final n = store.importJson(text);
      _say(context, 'Backup restaurado: $n ${n == 1 ? 'bolsa' : 'bolsas'}.');
    } on FormatException catch (e) {
      if (context.mounted) _say(context, e.message);
    } catch (e) {
      if (context.mounted) _say(context, 'Não foi possível restaurar: $e');
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.work, color: Maleta.amber),
            SizedBox(width: 10),
            Text('MALETA', style: TextStyle(letterSpacing: 3)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Procurar item',
            icon: const Icon(Icons.search),
            onPressed: store.bags.isEmpty
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => SearchScreen(store: store)),
                  ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Mais opções',
            onSelected: (v) => v == 'export' ? _export(context) : _import(context),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'export',
                enabled: store.bags.isNotEmpty,
                child: const ListTile(
                  leading: Icon(Icons.upload_file),
                  title: Text('Exportar backup'),
                ),
              ),
              const PopupMenuItem(
                value: 'import',
                child: ListTile(
                  leading: Icon(Icons.restore),
                  title: Text('Restaurar backup'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (startupError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.warning_amber, color: Maleta.danger),
                  title: const Text('Os dados salvos não puderam ser lidos.'),
                  subtitle: Text(
                    'Uma cópia do arquivo foi guardada. Você pode restaurar um backup pelo menu ⋮.\n$startupError',
                  ),
                ),
              ),
            ),
          Expanded(
            child: store.bags.isEmpty
                ? _Empty(
                    onCreate: () => _newBag(context),
                    onExample: () => _open(context, store.addExample()),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: store.bags.length + 1,
                    separatorBuilder: (context, i) => const SizedBox(height: 12),
                    itemBuilder: (context, i) => i == 0
                        ? _Header(bags: store.bags)
                        : _BagCard(
                            bag: store.bags[i - 1],
                            onTap: () => _open(context, store.bags[i - 1]),
                          ),
                  ),
          ),
        ],
      ),
      floatingActionButton: store.bags.isEmpty
          ? null
          : FloatingActionButton.extended(
              key: const Key('newBag'),
              onPressed: () => _newBag(context),
              icon: const Icon(Icons.add),
              label: const Text('Nova bolsa'),
            ),
    ),
  );
}

/// Título da lista com o resumo de todas as bolsas.
class _Header extends StatelessWidget {
  const _Header({required this.bags});
  final List<Bag> bags;

  @override
  Widget build(BuildContext context) {
    final items = bags.fold(0, (s, b) => s + b.items.length);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 4, 2, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Suas bolsas', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(
            '${bags.length} ${bags.length == 1 ? 'bolsa' : 'bolsas'} · $items ${items == 1 ? 'item guardado' : 'itens guardados'}',
            style: const TextStyle(color: Maleta.muted),
          ),
        ],
      ),
    );
  }
}

class _BagCard extends StatelessWidget {
  const _BagCard({required this.bag, required this.onTap});
  final Bag bag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final out = bag.stashedItems.length;
    final pct = (bag.fill * 100).round();
    final isCase = bag.layout == BagLayoutKind.maleta;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 104,
                height: 112,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Maleta.background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: BagPreview(bag: bag, width: 92, height: 100),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: (isCase ? CaseColors.leatherLight : Maleta.panelHigh).withValues(alpha: .8),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        BagLayoutKind.label(bag.layout),
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: .3),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      bag.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        '${bag.items.length} ${bag.items.length == 1 ? 'item' : 'itens'}',
                        '$pct% ocupada',
                        if (out > 0) '$out fora',
                      ].join(' · '),
                      style: const TextStyle(color: Maleta.muted, fontSize: 13),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: bag.fill.clamp(0, 1).toDouble(),
                        minHeight: 5,
                        color: bag.fill >= 1 ? Maleta.danger : Maleta.amber,
                        backgroundColor: Maleta.panelHigh,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right, color: Maleta.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onCreate, required this.onExample});
  final VoidCallback onCreate;
  final VoidCallback onExample;

  /// Ilustração: a mochila de exemplo com os itens guardados.
  static final _demo = InventoryStore.buildExample(() => 'demo-${_n++}');
  static int _n = 0;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BagPreview(bag: _demo, width: 200, height: 230),
          const SizedBox(height: 20),
          Text('Nenhuma bolsa ainda', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
            'Monte sua mochila ou maleta e encaixe cada item nos quadradinhos, '
            'como num inventário de jogo.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Maleta.muted),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            key: const Key('createFirstBag'),
            onPressed: onCreate,
            icon: const Icon(Icons.add),
            label: const Text('Criar minha primeira bolsa'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('createExample'),
            onPressed: onExample,
            icon: const Icon(Icons.visibility_outlined),
            label: const Text('Ver uma mochila de exemplo'),
          ),
        ],
      ),
    ),
  );
}
