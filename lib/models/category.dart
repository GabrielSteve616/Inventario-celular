import 'package:material_ui/material_ui.dart';

/// Categoria de um item: define a cor do bloco na maleta e o ícone.
class ItemCategory {
  const ItemCategory(this.id, this.label, this.color, this.icon);
  final String id;
  final String label;
  final Color color;
  final IconData icon;

  static const all = <ItemCategory>[
    ItemCategory('eletronicos', 'Eletrônicos', Color(0xff4f8fbf), Icons.devices),
    ItemCategory('papelaria', 'Papelaria', Color(0xffb0607a), Icons.edit),
    ItemCategory('documentos', 'Documentos', Color(0xffb8913e), Icons.badge),
    ItemCategory('dinheiro', 'Carteira', Color(0xff6c9a4e), Icons.account_balance_wallet),
    ItemCategory('higiene', 'Higiene', Color(0xff4fa392), Icons.soap),
    ItemCategory('remedios', 'Remédios', Color(0xffc45c5c), Icons.medication),
    ItemCategory('comida', 'Comida', Color(0xffc98a3e), Icons.lunch_dining),
    ItemCategory('roupas', 'Roupas', Color(0xff8f6fb8), Icons.checkroom),
    ItemCategory('ferramentas', 'Ferramentas', Color(0xff7d8a6a), Icons.build),
    ItemCategory('outros', 'Outros', Color(0xff8a8478), Icons.category),
  ];

  static ItemCategory byId(String id) =>
      all.firstWhere((c) => c.id == id, orElse: () => all.last);

  static bool isValid(String id) => all.any((c) => c.id == id);
}
