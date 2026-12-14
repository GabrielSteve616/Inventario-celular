import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:maleta/models/inventory.dart';
import 'package:maleta/services/inventory_store.dart';

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('maleta_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('salva e carrega bolsas com bolsos do disco', () async {
    final store = InventoryStore(dir);
    final bag = store.addBag('Mochila');
    final deck = store.addItem(bag, name: 'Steam Deck', category: 'eletronicos', w: 2, h: 4, kind: 'steam_deck');
    store.addItem(bag, name: 'Fone', w: 2, h: 1, note: 'bolso de fora');
    bag.compartmentById('top')!.cols = 7;
    await store.flush();
    store.updateBag(bag, name: 'Mochila');
    await store.flush();

    final again = InventoryStore(dir);
    await again.load();
    final b = again.bags.single;
    expect(b.name, 'Mochila');
    expect(b.layout, BagLayoutKind.bagaggio);
    expect(b.compartments, hasLength(6));
    expect(b.compartmentById('top')!.cols, 7, reason: 'tamanho editado é mantido');
    final d = b.itemById(deck.id)!;
    expect(d.kind, 'steam_deck');
    expect(d.compId, 'base');
    expect(b.items.last.note, 'bolso de fora');
  });

  test('formato 0.1 (uma grade só) vira Bagaggio sem perder itens', () {
    const v1 = '{"app":"maleta","version":1,"bags":[{"id":"b1","name":"Velha","cols":5,"rows":3,'
        '"items":[{"id":"i1","name":"Chave","w":1,"h":1,"x":2,"y":1},{"id":"i2","name":"Fora","w":1,"h":1}]}]}';
    final bag = InventoryStore.decode(v1).single;
    expect(bag.layout, BagLayoutKind.bagaggio);
    expect(bag.compartments, hasLength(6));
    expect(bag.itemById('i1')!.compId, 'base');
    expect(bag.itemById('i2')!.placed, isFalse, reason: 'quem estava fora continua fora');
  });

  test('mochila da 0.2 (zíperes) vira Bagaggio: zíperes vão para o bolso superior', () {
    const v2 = '{"app":"maleta","version":2,"bags":[{"id":"b1","name":"Antiga","layout":"mochila",'
        '"compartments":[{"id":"base","name":"Base","kind":"base","cols":6,"rows":5},'
        '{"id":"z1","name":"Zíper 1","kind":"zipper","cols":6,"rows":2},'
        '{"id":"z3","name":"Zíper 3","kind":"zipper","cols":6,"rows":2}],'
        '"items":[{"id":"t","name":"Tablet","kind":"tablet","w":3,"h":2,"comp":"z1","x":0,"y":0},'
        '{"id":"c","name":"Carteira","kind":"carteira","w":3,"h":2,"comp":"z3","x":0,"y":0}]}]}';
    final bag = InventoryStore.decode(v2).single;
    expect(bag.compartments.map((c) => c.id), ['base', 'top', 'f1', 'f2', 'sl', 'sr']);
    expect(bag.itemById('t')!.compId, 'top');
    expect(bag.itemById('c')!.placed, isTrue, reason: 'sobreposto, ganhou outro lugar');
    expect(bag.stashedItems, isEmpty);
  });

  test('Bagaggio da 0.3.0 (principal 6×5) cresce para a escala real 6×8', () {
    const v3 = '{"app":"maleta","version":2,"bags":[{"id":"b1","name":"M","layout":"bagaggio",'
        '"compartments":[{"id":"base","name":"Compartimento principal","kind":"base","cols":6,"rows":5},'
        '{"id":"top","name":"Bolso superior","kind":"zipper","cols":6,"rows":2}],'
        '"items":[{"id":"d","name":"Deck","w":2,"h":4,"comp":"base","x":0,"y":1}]}]}';
    final bag = InventoryStore.decode(v3).single;
    expect(bag.compartmentById('base')!.rows, 8);
    expect([bag.itemById('d')!.compId, bag.itemById('d')!.y], ['base', 1]);

    final again = InventoryStore.decode('{"app":"maleta","bags":[${jsonEncode(bag.toJson())}]}').single;
    again.compartmentById('base')!.rows = 5;
    final edited = InventoryStore.decode('{"app":"maleta","bags":[${jsonEncode(again.toJson())}]}').single;
    expect(edited.compartmentById('base')!.rows, 5, reason: 'tamanho escolhido depois da escala é respeitado');
  });

  test('carregador de celular salvo como 1×1 vira 2×2 sem tirar outro item', () {
    const json = '{"app":"maleta","bags":[{"id":"b1","name":"M","layout":"bagaggio","rev":2,'
        '"compartments":[{"id":"f1","name":"Frontal esq.","kind":"front","cols":3,"rows":3},'
        '{"id":"f2","name":"Frontal dir.","kind":"front","cols":3,"rows":3}],'
        '"items":[{"id":"c","name":"Carregador","kind":"carregador_celular","w":1,"h":1,"comp":"f1","x":1,"y":1},'
        '{"id":"e","name":"Estojo","kind":"estojo_caneta","w":1,"h":2,"comp":"f1","x":2,"y":0}]}]}';
    final bag = InventoryStore.decode(json).single;
    final charger = bag.itemById('c')!;
    expect([charger.w, charger.h, charger.placed], [2, 2, true]);
    expect([bag.itemById('e')!.compId, bag.itemById('e')!.x], ['f1', 2], reason: 'estojo continua onde estava');
    expect(bag.stashedItems, isEmpty);
  });

  test('maleta é salva e lida com o próprio modelo', () {
    final store = InventoryStore(dir, persist: false);
    final bag = store.addBag('Maleta', layout: BagLayoutKind.maleta);
    final deck = store.addItem(bag, name: 'Steam Deck', kind: 'steam_deck', w: 2, h: 4);
    expect(deck.compId, 'base');
    final back = InventoryStore.decode(store.exportJson()).single;
    expect(back.layout, BagLayoutKind.maleta);
    expect([back.compartments.single.cols, back.compartments.single.rows], [10, 6]);
    expect(back.itemById(deck.id)!.placed, isTrue);
  });

  test('arquivo ilegível é preservado e não sobrescrito', () async {
    File('${dir.path}${Platform.pathSeparator}maleta.json').writeAsStringSync('{quebrado');
    final store = InventoryStore(dir);
    await expectLater(store.load(), throwsFormatException);
    final kept = dir.listSync().whereType<File>().where((f) => f.path.contains('ilegivel'));
    expect(kept, hasLength(1));
  });

  test('item que não cabe em nenhum bolso vai para fora', () {
    final store = InventoryStore(dir, persist: false);
    final bag = store.addBag('Mini', compartments: [
      Compartment(id: 'base', name: 'Base', kind: PocketKind.base, cols: 3, rows: 2),
    ]);
    store.addItem(bag, name: 'Livro', w: 3, h: 2);
    final extra = store.addItem(bag, name: 'Caneta');
    expect(extra.placed, isFalse);
  });

  test('guarda-chuva vai para a lateral; mover entre bolsos e girar', () {
    final store = InventoryStore(dir, persist: false);
    final bag = store.addBag('Mochila');
    final umbrella = store.addItem(bag, name: 'Guarda-chuva', w: 1, h: 3, kind: 'guarda_chuva');
    expect(umbrella.compId, 'sl');
    expect(store.moveItem(bag, umbrella, 'top', 3, 0, 3, 1), isTrue);
    expect([umbrella.compId, umbrella.x, umbrella.y, umbrella.w], ['top', 3, 0, 3]);
    expect(store.moveItem(bag, umbrella, 'top', 4, 0, 3, 1), isFalse, reason: 'sairia do bolso');
    expect(store.rotateItem(bag, umbrella), isFalse, reason: 'bolso superior só tem 2 linhas');
  });

  test('transferir para outra bolsa', () {
    final store = InventoryStore(dir, persist: false);
    final a = store.addBag('A');
    final b = store.addBag('B');
    final item = store.addItem(a, name: 'Tablet', w: 3, h: 2, kind: 'tablet');
    expect(store.transferItem(a, item, b), isTrue);
    expect(a.items, isEmpty);
    expect(b.items.single.compId, 'top');
  });

  test('diminuir um bolso tira o que não cabe', () {
    final store = InventoryStore(dir, persist: false);
    final bag = store.addBag('Mochila');
    final item = store.addItem(bag, name: 'Casaco', w: 2, h: 2);
    store.moveItem(bag, item, 'base', 4, 3, 2, 2);
    store.moveItem(bag, item, 'base', 4, 6, 2, 2);
    final moved = store.updateBag(bag, edits: {'base': const CompartmentEdit(name: 'Principal', cols: 4, rows: 4)});
    expect(moved, 1);
    expect(item.placed, isFalse);
    expect(bag.compartmentById('base')!.name, 'Principal');
  });

  test('busca ignora acentos e diz o bolso', () {
    final store = InventoryStore(dir, persist: false);
    final bag = store.addBag('Mochila');
    store.addItem(bag, name: 'Garrafa de Água', w: 1, h: 3, kind: 'garrafa');
    store.addItem(bag, name: 'Remédio', note: 'dor de cabeça');
    final hit = store.search('agua').single;
    expect(hit.bag.describe(hit.item), startsWith('Lateral esq.'));
    expect(store.search('CABECA').single.bag.name, 'Mochila');
    expect(store.search('   '), isEmpty);
  });

  test('exemplo guarda todos os itens pedidos nos bolsos certos', () {
    final store = InventoryStore(dir, persist: false);
    final bag = store.addExample();
    expect(bag.items, hasLength(12));
    expect(bag.stashedItems, isEmpty);
    String where(String kind) => bag.items.firstWhere((i) => i.kind == kind).compId!;
    expect(where('steam_deck'), 'base');
    expect(where('penal'), 'base');
    expect(where('celular'), 'base');
    expect(where('guarda_chuva'), 'sl');
    expect(where('garrafa'), 'sr');
    expect(where('tablet'), 'top');
    expect(where('carregador_deck'), 'f1');
    expect(where('estojo_caneta'), 'f1');
    expect(where('carregador_celular'), 'f2');
    expect(where('caderno_desenho'), 'base');
    expect(where('caderno_desenho_grande'), 'base');
    expect(where('livro'), 'base');
  });

  test('backup exporta e restaura; arquivo estranho é recusado', () {
    final store = InventoryStore(dir, persist: false);
    store.addExample();
    final json = store.exportJson();

    final other = InventoryStore(dir, persist: false);
    other.addBag('Será substituída');
    expect(other.importJson(json), 1);
    expect(other.bags.single.name, 'Mochila Bagaggio');
    expect(other.bags.single.items.every((i) => i.placed), isTrue);

    expect(() => other.importJson('{"bags": []}'), throwsFormatException);
    expect(() => other.importJson('não é json'), throwsFormatException);
    expect(other.bags.single.name, 'Mochila Bagaggio', reason: 'dados ativos preservados');
  });
}
