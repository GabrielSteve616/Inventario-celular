import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../services/inventory_store.dart';
import '../theme/maleta_theme.dart';
import 'bag_screen.dart';

/// "Onde está meu…?" — procura em todas as bolsas pelo nome ou observação.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.store});
  final InventoryStore store;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hits = widget.store.search(_query.text);
    final typed = _query.text.trim().isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          key: const Key('searchField'),
          controller: _query,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            hintText: 'Onde está meu…?',
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
          onChanged: (_) => setState(() {}),
        ),
        actions: [
          if (typed)
            IconButton(
              tooltip: 'Limpar',
              icon: const Icon(Icons.close),
              onPressed: () => setState(_query.clear),
            ),
        ],
      ),
      body: !typed
          ? const _Hint('Digite o nome de um item para saber em qual bolsa ele está.')
          : hits.isEmpty
          ? _Hint('Nada encontrado para "${_query.text.trim()}".')
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: hits.length,
              separatorBuilder: (context, i) => const Divider(height: 1, indent: 72),
              itemBuilder: (context, i) {
                final h = hits[i];
                final cat = ItemCategory.byId(h.item.category);
                final where = h.bag.describe(h.item);
                return ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: cat.color,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(cat.icon, color: Colors.white, size: 22),
                  ),
                  title: Text(h.item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${h.bag.name} · $where', style: const TextStyle(color: Maleta.muted)),
                  trailing: const Icon(Icons.chevron_right, color: Maleta.muted),
                  onTap: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => BagScreen(
                        store: widget.store,
                        bagId: h.bag.id,
                        highlightId: h.item.id,
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Maleta.muted)),
    ),
  );
}
