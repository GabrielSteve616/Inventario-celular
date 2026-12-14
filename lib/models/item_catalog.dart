/// Item pronto do catálogo: nome, categoria, tamanho padrão e desenho.
/// [prefer] é o tipo de bolso onde ele entra primeiro, se couber.
class ItemPreset {
  const ItemPreset(this.kind, this.name, this.category, this.w, this.h, {this.prefer});
  final String kind;
  final String name;
  final String category;
  final int w;
  final int h;
  final String? prefer;

  static const all = <ItemPreset>[
    ItemPreset('estojo_caneta', 'Estojo de caneta', 'papelaria', 1, 2, prefer: 'front'),
    ItemPreset('penal', 'Penal organizador', 'papelaria', 2, 3, prefer: 'base'),
    ItemPreset('steam_deck', 'Steam Deck', 'eletronicos', 2, 4, prefer: 'base'),
    ItemPreset('tablet', 'Tablet', 'eletronicos', 3, 2, prefer: 'zipper'),
    ItemPreset('carregador_deck', 'Carregador do Steam Deck', 'eletronicos', 2, 2, prefer: 'front'),
    ItemPreset('carregador_celular', 'Carregador de celular', 'eletronicos', 2, 2, prefer: 'front'),
    ItemPreset('caderno_desenho', 'Caderno de desenho', 'papelaria', 3, 2, prefer: 'base'),
    ItemPreset('caderno_desenho_grande', 'Caderno de desenho grande', 'papelaria', 2, 4, prefer: 'base'),
    ItemPreset('livro', 'Livro de leitura', 'papelaria', 3, 2, prefer: 'base'),
    ItemPreset('guarda_chuva', 'Guarda-chuva', 'outros', 1, 3, prefer: 'side'),
    ItemPreset('celular', 'Celular', 'eletronicos', 2, 3, prefer: 'base'),
    ItemPreset('notebook', 'Notebook', 'eletronicos', 4, 3, prefer: 'base'),
    ItemPreset('garrafa', 'Garrafa', 'comida', 1, 3, prefer: 'side'),
    ItemPreset('carteira', 'Carteira', 'dinheiro', 2, 1, prefer: 'zipper'),
    ItemPreset('chaves', 'Chaves', 'outros', 1, 1, prefer: 'front'),
    ItemPreset('fone', 'Fone de ouvido', 'eletronicos', 2, 2, prefer: 'zipper'),
  ];

  /// Tamanhos que mudaram: itens salvos com o tamanho antigo (w×h) são
  /// atualizados ao abrir. Ex.: carregador de celular era 1×1, agora 2×2.
  static const resized = <String, (int, int)>{'carregador_celular': (1, 1)};

  static ItemPreset? byKind(String? kind) {
    for (final p in all) {
      if (p.kind == kind) return p;
    }
    return null;
  }
}
