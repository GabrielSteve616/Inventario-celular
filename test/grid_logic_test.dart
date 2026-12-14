import 'package:flutter_test/flutter_test.dart';
import 'package:maleta/models/grid_logic.dart';
import 'package:maleta/models/inventory.dart';
import 'package:maleta/models/item_catalog.dart';

Item _item(String id, int w, int h, [String? comp, int? x, int? y]) =>
    Item(id: id, name: id, w: w, h: h, compId: comp, x: x, y: y);

Bag _simple(int cols, int rows, [List<Item>? items]) => Bag(
  id: 'b',
  name: 'Bolsa',
  compartments: [Compartment(id: 'base', name: 'Base', kind: PocketKind.base, cols: cols, rows: rows)],
  items: items,
);

void main() {
  group('canPlace', () {
    final bag = _simple(4, 3, [_item('a', 2, 2, 'base', 0, 0)]);
    final c = bag.compartments.single;

    test('recusa fora da grade', () {
      expect(GridLogic.canPlace(bag, c, 3, 0, 2, 1), isFalse);
      expect(GridLogic.canPlace(bag, c, 0, 2, 1, 2), isFalse);
      expect(GridLogic.canPlace(bag, c, -1, 0, 1, 1), isFalse);
    });

    test('recusa sobreposição e aceita espaço livre', () {
      expect(GridLogic.canPlace(bag, c, 1, 1, 2, 2), isFalse);
      expect(GridLogic.canPlace(bag, c, 2, 0, 2, 3), isTrue);
    });

    test('ignora o próprio item ao mover', () {
      expect(GridLogic.canPlace(bag, c, 1, 0, 2, 2, exceptId: 'a'), isTrue);
    });
  });

  test('itens em bolsos diferentes não se sobrepõem', () {
    final bag = Bag(id: 'b', name: 'Mochila', items: [_item('a', 2, 2, 'top', 0, 0)]);
    final base = bag.compartmentById('base')!;
    final top = bag.compartmentById('top')!;
    expect(GridLogic.canPlace(bag, base, 0, 0, 2, 2), isTrue);
    expect(GridLogic.canPlace(bag, top, 0, 0, 2, 2), isFalse);
  });

  test('findSpot gira o item quando só cabe deitado', () {
    final bag = _simple(4, 2);
    final c = bag.compartments.single;
    expect(GridLogic.findSpot(bag, c, 1, 4)!.rotated, isTrue);
    expect(GridLogic.findSpot(bag, c, 1, 4, allowRotate: false), isNull);
  });

  test('placeAnywhere usa o bolso preferido e passa para o próximo', () {
    final bag = Bag(id: 'b', name: 'Mochila');
    final umbrella = _item('guarda', 1, 3);
    bag.items.add(umbrella);
    expect(GridLogic.placeAnywhere(bag, umbrella, prefer: PocketKind.side), isTrue);
    expect(umbrella.compId, 'sl');

    final full = _simple(3, 2, [_item('a', 3, 2, 'base', 0, 0)]);
    final extra = _item('c', 1, 1);
    full.items.add(extra);
    expect(GridLogic.placeAnywhere(full, extra), isFalse);
    expect(extra.placed, isFalse);
  });

  test('autoPack mantém itens no bolso e encaixa o que estava fora', () {
    final bag = Bag(id: 'b', name: 'Mochila', items: [
      _item('1', 1, 1, 'f1', 2, 1),
      _item('2', 2, 2, 'f1', 0, 0),
      _item('fora', 3, 2),
    ]);
    expect(GridLogic.autoPack(bag), 0);
    expect(bag.itemById('1')!.compId, 'f1');
    expect(bag.itemById('2')!.compId, 'f1');
    expect(bag.itemById('fora')!.placed, isTrue);
    for (final a in bag.placedItems) {
      final c = bag.compartmentById(a.compId)!;
      expect(GridLogic.canPlace(bag, c, a.x!, a.y!, a.w, a.h, exceptId: a.id), isTrue, reason: '${a.id} sobreposto');
    }
  });

  test('autoPack informa itens que não couberam', () {
    final bag = _simple(3, 3, [_item('grande', 3, 3), _item('sobra', 1, 1)]);
    expect(GridLogic.autoPack(bag), 1);
    expect(bag.itemById('sobra')!.placed, isFalse);
  });

  test('fitToBounds tira itens de um bolso que diminuiu', () {
    final bag = _simple(6, 4, [_item('dentro', 2, 2, 'base', 0, 0), _item('fora', 2, 2, 'base', 4, 2)]);
    bag.compartments.single
      ..cols = 4
      ..rows = 3;
    expect(GridLogic.fitToBounds(bag), 1);
    expect(bag.itemById('dentro')!.placed, isTrue);
    expect(bag.itemById('fora')!.placed, isFalse);
  });

  test('itens do catálogo têm os tamanhos pedidos', () {
    final sizes = {for (final p in ItemPreset.all) p.kind: '${p.w}x${p.h}'};
    expect(sizes['estojo_caneta'], '1x2');
    expect(sizes['penal'], '2x3');
    expect(sizes['steam_deck'], '2x4');
    expect(sizes['tablet'], '3x2');
    expect(sizes['carregador_deck'], '2x2');
    expect(sizes['carregador_celular'], '2x2');
    expect(sizes['caderno_desenho'], '3x2');
    expect(sizes['caderno_desenho_grande'], '2x4');
    expect(sizes['livro'], '3x2');
    expect(sizes['guarda_chuva'], '1x3');
    expect(sizes['celular'], '2x3');
  });

  test('Bagaggio tem principal, bolso superior, 2 frontais e 2 laterais', () {
    final kinds = Compartment.bagaggio().map((c) => c.kind).toList();
    expect(kinds.where((k) => k == PocketKind.base), hasLength(1));
    expect(kinds.where((k) => k == PocketKind.zipper), hasLength(1));
    expect(kinds.where((k) => k == PocketKind.front), hasLength(2));
    expect(kinds.where((k) => k == PocketKind.side), hasLength(2));
  });
}
