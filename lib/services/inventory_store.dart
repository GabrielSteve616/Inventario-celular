import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../models/grid_logic.dart';
import '../models/inventory.dart';
import '../models/item_catalog.dart';

/// Resultado de uma busca: o item e a bolsa onde ele está.
class SearchHit {
  const SearchHit(this.bag, this.item);
  final Bag bag;
  final Item item;
}

/// Novo tamanho/nome de um compartimento, usado ao editar a bolsa.
class CompartmentEdit {
  const CompartmentEdit({required this.name, required this.cols, required this.rows});
  final String name;
  final int cols;
  final int rows;
}

/// Guarda todas as bolsas num único arquivo JSON privado do app
/// (`maleta.json`), com gravação atômica e em fila.
class InventoryStore extends ChangeNotifier {
  InventoryStore(this.root, {this.persist = true});

  static const formatVersion = 2;

  final Directory root;

  /// Desligado nos testes de interface, onde não há disco real.
  final bool persist;

  final List<Bag> bags = [];
  Future<void> _queue = Future.value();
  final _rand = math.Random();
  int _seq = 0;

  File get file => File('${root.path}${Platform.pathSeparator}maleta.json');

  Future<void> load() async {
    if (!persist) return;
    await root.create(recursive: true);
    if (!await file.exists()) return;
    try {
      final text = await file.readAsString();
      bags
        ..clear()
        ..addAll(decode(text));
    } on FormatException {
      // Guarda o arquivo ilegível para não sobrescrevê-lo na próxima gravação.
      final stamp = DateTime.now().millisecondsSinceEpoch;
      await file.rename('${root.path}${Platform.pathSeparator}maleta.ilegivel-$stamp.json');
      rethrow;
    }
    notifyListeners();
  }

  /// Aguarda as gravações pendentes.
  Future<void> flush() => _queue;

  void _changed() {
    notifyListeners();
    if (!persist) return;
    final snapshot = encode();
    _queue = _queue.then((_) => _write(snapshot)).catchError((Object e) {
      debugPrint('Falha ao salvar: $e');
    });
  }

  Future<void> _write(String text) async {
    await root.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(text, flush: true);
    await tmp.rename(file.path);
  }

  String newId() {
    _seq++;
    final t = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final r = _rand.nextInt(1 << 30).toRadixString(36);
    return '$t$_seq$r';
  }

  // ---------- serialização ----------

  String encode() => const JsonEncoder.withIndent('  ').convert({
    'app': 'maleta',
    'version': formatVersion,
    'bags': [for (final b in bags) b.toJson()],
  });

  /// Lê o JSON e valida tudo antes de devolver; lança [FormatException]
  /// se o arquivo não for um backup da Maleta. Aceita a versão 0.1.
  static List<Bag> decode(String text) {
    final Object? data;
    try {
      data = jsonDecode(text);
    } on FormatException {
      throw const FormatException('O arquivo não é um JSON válido.');
    }
    if (data is! Map || data['app'] != 'maleta' || data['bags'] is! List) {
      throw const FormatException('Este arquivo não é um backup da Maleta.');
    }
    final result = <Bag>[];
    for (final raw in data['bags'] as List) {
      if (raw is! Map) continue;
      final bag = Bag.fromJson(Map<String, dynamic>.from(raw));
      // Itens prontos cujo tamanho padrão mudou (ex.: carregador 1×1 → 2×2).
      final wasPlaced = {...bag.needsPlace, for (final it in bag.placedItems) it.id};
      for (final it in bag.items) {
        final old = ItemPreset.resized[it.kind];
        final p = ItemPreset.byKind(it.kind);
        if (old == null || p == null) continue;
        final (ow, oh) = old;
        if ((it.w == ow && it.h == oh) || (it.w == oh && it.h == ow)) {
          it
            ..w = p.w
            ..h = p.h;
          // Se o tamanho novo não cabe onde estava, ele é que muda de lugar,
          // não os vizinhos.
          final c = bag.compartmentById(it.compId);
          if (it.placed && (c == null || !GridLogic.canPlace(bag, c, it.x!, it.y!, it.w, it.h, exceptId: it.id))) {
            it.unplace();
          }
        }
      }
      GridLogic.fitToBounds(bag);
      // Itens que estavam guardados e perderam o lugar (bolso de modelo
      // antigo, tamanho novo ou sobreposição) procuram outro bolso antes
      // de irem para fora.
      for (final it in bag.items) {
        if (wasPlaced.contains(it.id) && !it.placed) {
          GridLogic.placeAnywhere(bag, it, prefer: ItemPreset.byKind(it.kind)?.prefer);
        }
      }
      bag.needsPlace.clear();
      result.add(bag);
    }
    return result;
  }

  String exportJson() => encode();

  /// Substitui todas as bolsas pelo conteúdo do backup.
  /// Retorna quantas bolsas foram restauradas.
  int importJson(String text) {
    final restored = decode(text);
    bags
      ..clear()
      ..addAll(restored);
    _changed();
    return restored.length;
  }

  // ---------- bolsas ----------

  Bag? bagById(String id) {
    for (final b in bags) {
      if (b.id == id) return b;
    }
    return null;
  }

  /// Cria uma bolsa do modelo [layout] (mochila Bagaggio ou maleta).
  /// [compartments] vem do formulário (tamanhos ajustados); se nulo, usa
  /// os bolsos padrão do modelo.
  Bag addBag(String name, {String layout = BagLayoutKind.bagaggio, List<Compartment>? compartments}) {
    final bag = Bag(id: newId(), name: name.trim(), layout: layout, compartments: compartments);
    bags.add(bag);
    _changed();
    return bag;
  }

  /// Altera a bolsa. [edits] usa o id do compartimento. Retorna quantos
  /// itens saíram dos bolsos porque eles ficaram menores.
  int updateBag(Bag bag, {String? name, Map<String, CompartmentEdit>? edits}) {
    if (name != null) bag.name = name.trim();
    if (edits != null) {
      for (final c in bag.compartments) {
        final e = edits[c.id];
        if (e == null) continue;
        if (e.name.trim().isNotEmpty) c.name = e.name.trim();
        c.cols = e.cols.clamp(Limits.minSide, Limits.maxSide);
        c.rows = e.rows.clamp(Limits.minSide, Limits.maxSide);
      }
    }
    final moved = GridLogic.fitToBounds(bag);
    _changed();
    return moved;
  }

  void deleteBag(Bag bag) {
    bags.remove(bag);
    _changed();
  }

  // ---------- itens ----------

  /// Cria o item e tenta guardá-lo, começando pelo bolso preferido do
  /// catálogo (ex.: guarda-chuva na lateral).
  Item addItem(
    Bag bag, {
    required String name,
    String category = 'outros',
    int w = 1,
    int h = 1,
    String note = '',
    String? kind,
  }) {
    final item = Item(
      id: newId(),
      name: name.trim(),
      category: category,
      note: note.trim(),
      kind: kind,
      w: w.clamp(1, Limits.maxItemSide),
      h: h.clamp(1, Limits.maxItemSide),
    );
    bag.items.add(item);
    GridLogic.placeAnywhere(bag, item, prefer: ItemPreset.byKind(kind)?.prefer);
    _changed();
    return item;
  }

  /// Edita o item. Se o tamanho mudou e não cabe mais onde estava,
  /// procura outro lugar; sem espaço, vai para fora da bolsa.
  /// Retorna se o item continua dentro da bolsa.
  bool updateItem(
    Bag bag,
    Item item, {
    String? name,
    String? category,
    String? note,
    int? w,
    int? h,
    String? kind,
    bool clearKind = false,
  }) {
    if (name != null) item.name = name.trim();
    if (category != null) item.category = category;
    if (note != null) item.note = note.trim();
    if (kind != null) item.kind = kind;
    if (clearKind) item.kind = null;
    final nw = (w ?? item.w).clamp(1, Limits.maxItemSide);
    final nh = (h ?? item.h).clamp(1, Limits.maxItemSide);
    if (nw != item.w || nh != item.h) {
      item.w = nw;
      item.h = nh;
      final c = bag.compartmentById(item.compId);
      if (item.placed &&
          (c == null ||
              !GridLogic.canPlace(bag, c, item.x!, item.y!, nw, nh, exceptId: item.id))) {
        final placed = c != null && GridLogic.placeIn(bag, c, item);
        if (!placed) GridLogic.placeAnywhere(bag, item);
      }
    }
    _changed();
    return item.placed;
  }

  /// Move o item para ([x],[y]) do compartimento [compId] com tamanho
  /// [w]×[h] (permite soltar girado).
  bool moveItem(Bag bag, Item item, String compId, int x, int y, int w, int h) {
    final c = bag.compartmentById(compId);
    if (c == null || !GridLogic.canPlace(bag, c, x, y, w, h, exceptId: item.id)) {
      return false;
    }
    item
      ..w = w
      ..h = h
      ..compId = compId
      ..x = x
      ..y = y;
    _changed();
    return true;
  }

  /// Gira o item. Dentro de um bolso: tenta no mesmo lugar e, se não der,
  /// em outro espaço do mesmo bolso. Retorna falso se não houver como girar.
  bool rotateItem(Bag bag, Item item) {
    if (item.w == item.h) return true;
    final c = bag.compartmentById(item.compId);
    if (!item.placed || c == null) {
      item.rotate();
      _changed();
      return true;
    }
    if (GridLogic.canPlace(bag, c, item.x!, item.y!, item.h, item.w, exceptId: item.id)) {
      item.rotate();
      _changed();
      return true;
    }
    final s = GridLogic.findSpot(bag, c, item.h, item.w, exceptId: item.id, allowRotate: false);
    if (s == null) return false;
    item
      ..rotate()
      ..x = s.x
      ..y = s.y;
    _changed();
    return true;
  }

  void stashItem(Bag bag, Item item) {
    item.unplace();
    _changed();
  }

  /// Tenta guardar um item que está fora da bolsa.
  bool placeFromStash(Bag bag, Item item) {
    final ok = GridLogic.placeAnywhere(bag, item, prefer: ItemPreset.byKind(item.kind)?.prefer);
    if (ok) _changed();
    return ok;
  }

  void deleteItem(Bag bag, Item item) {
    bag.items.remove(item);
    _changed();
  }

  /// Leva o item para outra bolsa. Retorna se coube dentro dela.
  bool transferItem(Bag from, Item item, Bag to) {
    from.items.remove(item);
    item.unplace();
    to.items.add(item);
    final ok = GridLogic.placeAnywhere(to, item, prefer: ItemPreset.byKind(item.kind)?.prefer);
    _changed();
    return ok;
  }

  /// Reorganiza a bolsa. Retorna quantos itens ficaram de fora.
  int autoPack(Bag bag) {
    final left = GridLogic.autoPack(bag);
    _changed();
    return left;
  }

  // ---------- busca ----------

  List<SearchHit> search(String query) {
    final q = fold(query.trim());
    if (q.isEmpty) return const [];
    final hits = <SearchHit>[];
    for (final b in bags) {
      for (final i in b.items) {
        if (fold(i.name).contains(q) || fold(i.note).contains(q)) {
          hits.add(SearchHit(b, i));
        }
      }
    }
    hits.sort((a, b) => a.item.name.compareTo(b.item.name));
    return hits;
  }

  // ---------- exemplo ----------

  /// Cria a mochila de exemplo com os itens do catálogo já guardados.
  Bag addExample() {
    final bag = buildExample(newId);
    bags.add(bag);
    _changed();
    return bag;
  }

  /// Monta a mochila de exemplo sem guardá-la (também usada como ilustração).
  static Bag buildExample(String Function() newId) {
    final bag = Bag(id: newId(), name: 'Mochila Bagaggio');
    const kinds = [
      'steam_deck',
      'penal',
      'celular',
      'tablet',
      'carregador_deck',
      'estojo_caneta',
      'carregador_celular',
      'guarda_chuva',
      'garrafa',
      'caderno_desenho',
      'caderno_desenho_grande',
      'livro',
    ];
    for (final k in kinds) {
      final p = ItemPreset.byKind(k)!;
      final item = Item(id: newId(), name: p.name, category: p.category, kind: p.kind, w: p.w, h: p.h);
      bag.items.add(item);
      // A garrafa vai no bolso lateral do outro lado do guarda-chuva.
      final right = k == 'garrafa' ? bag.compartmentById('sr') : null;
      if (right == null || !GridLogic.placeIn(bag, right, item)) {
        GridLogic.placeAnywhere(bag, item, prefer: p.prefer);
      }
    }
    return bag;
  }
}

/// Minúsculas e sem acentos, para a busca encontrar "agua" em "Água".
String fold(String s) {
  const from = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const to = 'aaaaaeeeeiiiiooooouuuucn';
  final lower = s.toLowerCase();
  final out = StringBuffer();
  for (final ch in lower.split('')) {
    final i = from.indexOf(ch);
    out.write(i >= 0 ? to[i] : ch);
  }
  return out.toString();
}
