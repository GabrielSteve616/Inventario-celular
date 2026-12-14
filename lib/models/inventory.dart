import 'category.dart';

/// Limites da grade.
abstract final class Limits {
  static const minSide = 1, maxSide = 12;
  static const maxItemSide = 8;
  static const maxName = 40;
  static const maxNote = 200;
}

/// Tipos de compartimento. Definem onde o bolso aparece no desenho da mochila.
abstract final class PocketKind {
  static const base = 'base'; // compartimento principal com zíper
  static const zipper = 'zipper'; // bolso superior frontal (horizontal, com zíper)
  static const front = 'front'; // bolsos frontais com zíper e contorno claro
  static const side = 'side'; // bolsos laterais abertos (garrafa)
  static const all = [base, zipper, front, side];
}

/// Modelos de bolsa: a mochila Bagaggio preta e a maleta de inventário
/// (maleta de couro com uma grade grande, no estilo dos jogos de sobrevivência).
abstract final class BagLayoutKind {
  static const bagaggio = 'bagaggio';
  static const maleta = 'maleta';
  static const all = [bagaggio, maleta];

  static String label(String layout) => layout == maleta ? 'Maleta de inventário' : 'Mochila Bagaggio';

  static List<Compartment> defaults(String layout) =>
      layout == maleta ? Compartment.maleta() : Compartment.bagaggio();
}

/// Ficha técnica da mochila Bagaggio preta (Grease Collection).
abstract final class BagSpec {
  static const title = 'Mochila Bagaggio preta – Grease Collection';
  static const widthCm = 32.0;

  /// Colunas do compartimento principal que correspondem à largura.
  static const widthCols = 6;

  /// Lado de um quadrado da grade, em cm (≈ 5,3).
  static const cellCm = widthCm / widthCols;

  /// Revisão dos tamanhos padrão dos bolsos (2 = escala pelas medidas).
  static const rev = 2;

  /// "1 quadrado ≈ 5,3 cm".
  static String get cellLabel => '1 quadrado ≈ ${cellCm.toStringAsFixed(1).replaceAll('.', ',')} cm';

  /// Medidas formatadas para mostrar no app.
  static const lines = [
    'Altura: 44,5 cm',
    'Largura: 32 cm',
    'Profundidade: 16 cm',
    'Capacidade: 22,7 litros',
    'Peso: 600 g',
    'Material: Poliéster',
  ];
}

/// Um compartimento da bolsa, com sua própria grade de [cols] × [rows].
class Compartment {
  Compartment({
    required this.id,
    required this.name,
    required this.kind,
    required this.cols,
    required this.rows,
  });

  final String id;
  String name;
  final String kind;
  int cols;
  int rows;

  int get capacity => cols * rows;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'kind': kind,
    'cols': cols,
    'rows': rows,
  };

  factory Compartment.fromJson(Map<String, dynamic> j) {
    final id = j['id'], name = j['name'], kind = j['kind'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('Compartimento sem identificador.');
    }
    return Compartment(
      id: id,
      name: name is String && name.trim().isNotEmpty ? _cut(name.trim(), 24) : 'Bolso',
      kind: kind is String && PocketKind.all.contains(kind) ? kind : PocketKind.base,
      cols: _clamp(j['cols'], Limits.minSide, Limits.maxSide, 4),
      rows: _clamp(j['rows'], Limits.minSide, Limits.maxSide, 3),
    );
  }

  /// Compartimentos da mochila Bagaggio preta (Grease Collection):
  /// principal com zíper, bolso superior frontal horizontal, 2 bolsos
  /// frontais com zíper e 2 bolsos laterais abertos para garrafa.
  ///
  /// Escala pelas medidas reais ([BagSpec]): 6 colunas = 32 cm de largura,
  /// cada quadrado ≈ 5,3 cm; 44,5 cm de altura ≈ 8 linhas.
  static List<Compartment> bagaggio() => [
    Compartment(id: 'base', name: 'Compartimento principal', kind: PocketKind.base, cols: 6, rows: 8),
    Compartment(id: 'top', name: 'Bolso superior', kind: PocketKind.zipper, cols: 6, rows: 2),
    Compartment(id: 'f1', name: 'Frontal esq.', kind: PocketKind.front, cols: 3, rows: 3),
    Compartment(id: 'f2', name: 'Frontal dir.', kind: PocketKind.front, cols: 3, rows: 3),
    Compartment(id: 'sl', name: 'Lateral esq.', kind: PocketKind.side, cols: 2, rows: 4),
    Compartment(id: 'sr', name: 'Lateral dir.', kind: PocketKind.side, cols: 2, rows: 4),
  ];

  /// Maleta de inventário: um único interior quadriculado de 10 × 6.
  static List<Compartment> maleta() => [
    Compartment(id: 'base', name: 'Interior da maleta', kind: PocketKind.base, cols: 10, rows: 6),
  ];

  /// Onde ficam os itens de bolsos dos modelos antigos (0.1 e 0.2).
  static const legacyMap = {'z1': 'top', 'z2': 'top', 'z3': 'top'};
}

/// Um item. Ocupa [w] × [h] quadrados. Sem compartimento ([compId] nulo)
/// significa que está "fora da bolsa". [kind] liga o item a um desenho
/// do catálogo (estojo, Steam Deck…); nulo usa o ícone da categoria.
class Item {
  Item({
    required this.id,
    required this.name,
    this.category = 'outros',
    this.note = '',
    this.kind,
    this.w = 1,
    this.h = 1,
    this.compId,
    this.x,
    this.y,
  });

  final String id;
  String name;
  String category;
  String note;
  String? kind;
  int w;
  int h;
  String? compId;
  int? x;
  int? y;

  bool get placed => compId != null && x != null && y != null;
  int get area => w * h;

  void rotate() {
    final t = w;
    w = h;
    h = t;
  }

  void unplace() {
    compId = null;
    x = null;
    y = null;
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'note': note,
    'kind': kind,
    'w': w,
    'h': h,
    'comp': compId,
    'x': x,
    'y': y,
  };

  factory Item.fromJson(Map<String, dynamic> j, {String? legacyComp}) {
    final id = j['id'];
    final name = j['name'];
    if (id is! String || id.isEmpty || name is! String) {
      throw const FormatException('Item sem identificador ou nome.');
    }
    final cat = j['category'];
    final note = j['note'];
    final kind = j['kind'];
    final x = j['x'], y = j['y'];
    final hasPos = x is int && y is int;
    final comp = j['comp'];
    return Item(
      id: id,
      name: _cut(name.trim(), Limits.maxName),
      category: cat is String && ItemCategory.isValid(cat) ? cat : 'outros',
      note: note is String ? _cut(note, Limits.maxNote) : '',
      kind: kind is String && kind.isNotEmpty ? kind : null,
      w: _clamp(j['w'], 1, Limits.maxItemSide, 1),
      h: _clamp(j['h'], 1, Limits.maxItemSide, 1),
      compId: hasPos ? (comp is String ? comp : legacyComp) : null,
      x: hasPos ? x : null,
      y: hasPos ? y : null,
    );
  }
}

/// Uma bolsa com seus compartimentos e itens.
class Bag {
  Bag({
    required this.id,
    required this.name,
    this.style = 0,
    this.layout = BagLayoutKind.bagaggio,
    List<Compartment>? compartments,
    List<Item>? items,
  }) : compartments = compartments ?? BagLayoutKind.defaults(layout),
       items = items ?? [];

  final String id;
  String name;

  /// Mantido no arquivo por compatibilidade; a mochila é sempre preta.
  int style;
  final String layout;
  final List<Compartment> compartments;
  final List<Item> items;

  /// Itens que estavam guardados num modelo antigo e precisam de um novo
  /// lugar na Bagaggio (preenchido só ao ler arquivos antigos).
  final Set<String> needsPlace = {};

  int get capacity => compartments.fold(0, (s, c) => s + c.capacity);
  Iterable<Item> get placedItems => items.where((i) => i.placed);
  Iterable<Item> get stashedItems => items.where((i) => !i.placed);
  Iterable<Item> itemsIn(String compId) => items.where((i) => i.placed && i.compId == compId);
  int get usedCells => placedItems.fold(0, (s, i) => s + i.area);
  double get fill => capacity == 0 ? 0 : usedCells / capacity;

  Item? itemById(String id) {
    for (final i in items) {
      if (i.id == id) return i;
    }
    return null;
  }

  Compartment? compartmentById(String? id) {
    for (final c in compartments) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// "Zíper 2 · coluna 3, linha 1" ou "fora da bolsa".
  String describe(Item item) {
    final c = compartmentById(item.compId);
    if (!item.placed || c == null) return 'fora da bolsa';
    return '${c.name} · coluna ${item.x! + 1}, linha ${item.y! + 1}';
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'style': style,
    'layout': layout,
    'rev': BagSpec.rev,
    'compartments': [for (final c in compartments) c.toJson()],
    'items': [for (final i in items) i.toJson()],
  };

  factory Bag.fromJson(Map<String, dynamic> j) {
    final id = j['id'];
    final name = j['name'];
    if (id is! String || id.isEmpty || name is! String) {
      throw const FormatException('Bolsa sem identificador ou nome.');
    }
    final rawComps = j['compartments'];
    final layout = j['layout'];
    final current = BagLayoutKind.all.contains(layout) && rawComps is List;
    final comps = current
        ? [
            for (final c in rawComps)
              if (c is Map) Compartment.fromJson(Map<String, dynamic>.from(c)),
          ]
        : Compartment.bagaggio();
    if (comps.isEmpty) throw const FormatException('Bolsa sem compartimentos.');
    if (current && layout == BagLayoutKind.bagaggio && j['rev'] != BagSpec.rev) {
      // 0.3.0 usava 6 × 5 no principal; a escala pelas medidas reais dá 6 × 8.
      // Só cresce, então nenhum item sai do lugar.
      for (final c in comps) {
        if (c.id == 'base' && c.cols == 6 && c.rows == 5) c.rows = 8;
      }
    }
    // Versão 0.1 não tinha bolsos: tudo estava na "base".
    final legacy = rawComps is List ? null : 'base';
    final rawItems = j['items'];
    final items = rawItems is List
        ? [
            for (final i in rawItems)
              if (i is Map) Item.fromJson(Map<String, dynamic>.from(i), legacyComp: legacy),
          ]
        : <Item>[];
    final bag = Bag(
      id: id,
      name: _cut(name.trim(), 30),
      layout: current ? layout as String : BagLayoutKind.bagaggio,
      compartments: comps,
      items: items,
    );
    final ids = comps.map((c) => c.id).toSet();
    for (final it in items) {
      if (it.compId == null) continue;
      if (!current) {
        // Modelo antigo: leva o item para o bolso equivalente da Bagaggio.
        bag.needsPlace.add(it.id);
        it.compId = Compartment.legacyMap[it.compId] ?? it.compId;
      }
      if (!ids.contains(it.compId)) it.unplace();
    }
    return bag;
  }
}

String _cut(String s, int max) => s.length > max ? s.substring(0, max) : s;

int _clamp(Object? v, int min, int max, int fallback) {
  if (v is! int) return fallback;
  return v < min ? min : (v > max ? max : v);
}
