import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:maleta/main.dart';
import 'package:maleta/models/inventory.dart';
import 'package:maleta/services/inventory_store.dart';
import 'package:maleta/widgets/bag_layout.dart';
import 'package:maleta/widgets/item_tile.dart';
import 'package:material_ui/material_ui.dart';

InventoryStore _store() => InventoryStore(Directory.systemTemp, persist: false);

Future<void> _phone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2280);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
}

Finder _tileOf(String name) =>
    find.byWidgetPredicate((w) => w is ItemTile && w.item.name == name && !w.ghost).first;

/// Arrasta [tile] até a célula ([x],[y]) do bolso [compId].
Future<void> _dragTo(WidgetTester tester, Finder tile, String compId, int x, int y, double cell) async {
  final panel = tester.getTopLeft(find.byKey(ValueKey('panel-$compId')));
  const inset = BagLayout.pad + BagLayout.border + 1;
  final origin = panel + const Offset(inset, BagLayout.header + inset);
  final target = origin + Offset(x * cell, y * cell);
  final from = tester.getTopLeft(tile);
  final gesture = await tester.startGesture(tester.getCenter(tile));
  await tester.pump(const Duration(milliseconds: 50));
  await gesture.moveBy((target - from) * .5);
  await tester.pump();
  await gesture.moveBy((target - from) * .5);
  await tester.pump();
  await gesture.up();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('primeira abertura mostra o estado vazio e abre a mochila de exemplo', (tester) async {
    await _phone(tester);
    final store = _store();
    await tester.pumpWidget(MaletaApp(store: store));
    expect(find.text('Nenhuma bolsa ainda'), findsOneWidget);

    await tester.tap(find.byKey(const Key('createExample')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Mochila Bagaggio'), findsOneWidget);
    // Um bolso por vez, na ordem: principal, superior, frente, laterais.
    final tabs = ['Principal', 'Superior', 'Frente', 'Laterais'];
    for (var i = 0; i < tabs.length; i++) {
      expect(find.descendant(of: find.byKey(Key('tab-$i')), matching: find.text(tabs[i])), findsOneWidget, reason: tabs[i]);
    }
    expect(find.text('Compartimento principal'), findsOneWidget);
    expect(find.text('Bolso superior'), findsNothing);
    expect(find.byType(ItemTile), findsNWidgets(6), reason: 'só os itens do principal');

    await tester.tap(find.byKey(const Key('nextPocket')));
    await tester.pumpAndSettle();
    expect(find.text('Bolso superior'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tab-2')));
    await tester.pumpAndSettle();
    expect(find.text('Frontal esq.'), findsOneWidget);
    expect(find.text('Frontal dir.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('toggleView')));
    await tester.pumpAndSettle();
    for (final pocket in [
      'Compartimento principal',
      'Bolso superior',
      'Frontal esq.',
      'Frontal dir.',
      'Lateral esq.',
      'Lateral dir.',
    ]) {
      expect(find.text(pocket), findsOneWidget, reason: pocket);
    }
    expect(find.byType(ItemTile), findsNWidgets(12));
  });

  testWidgets('arrastar até a seta leva o item para outro bolso', (tester) async {
    await _phone(tester);
    final store = _store();
    final bag = store.addBag('Teste');
    final keys = store.addItem(bag, name: 'Chaves', kind: 'chaves');
    await tester.pumpWidget(MaletaApp(store: store));
    await tester.tap(find.text('Teste'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tab-2')));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(tester.getCenter(_tileOf('Chaves')));
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.moveTo(tester.getCenter(find.byKey(const Key('prevPocket'))) + const Offset(0, -10));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 4));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('Bolso superior'), findsOneWidget, reason: 'segurar na seta troca de bolso');

    final panel = tester.getTopLeft(find.byKey(const ValueKey('panel-top')));
    const inset = BagLayout.pad + BagLayout.border + 1;
    await gesture.moveTo(panel + const Offset(inset + 6, BagLayout.header + inset + 6));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect([keys.compId, keys.x, keys.y], ['top', 0, 0]);
  });

  testWidgets('cria mochila e guarda um item pronto do catálogo', (tester) async {
    await _phone(tester);
    final store = _store();
    await tester.pumpWidget(MaletaApp(store: store));

    await tester.tap(find.byKey(const Key('createFirstBag')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('bagName')), 'Mochila da escola');
    await tester.tap(find.byKey(const Key('saveBag')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Mochila da escola'), findsOneWidget);

    await tester.tap(find.byKey(const Key('addItem')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('preset-tablet')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('saveItem')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveItem')));
    await tester.pumpAndSettle();

    final item = store.bags.single.items.single;
    expect(item.name, 'Tablet');
    expect(item.kind, 'tablet');
    expect([item.w, item.h, item.compId], [3, 2, 'top']);
    expect(find.text('Girar'), findsOneWidget, reason: 'item novo fica selecionado');
  });

  testWidgets('cria uma maleta de inventário com interior único', (tester) async {
    await _phone(tester);
    final store = _store();
    await tester.pumpWidget(MaletaApp(store: store));

    await tester.tap(find.byKey(const Key('createFirstBag')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('bagName')), 'Maleta');
    await tester.tap(find.byKey(const Key('model-maleta')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bagSpec')), findsNothing, reason: 'ficha técnica é só da Bagaggio');
    await tester.tap(find.byKey(const Key('saveBag')));
    await tester.pumpAndSettle();

    final bag = store.bags.single;
    expect(bag.layout, BagLayoutKind.maleta);
    expect(bag.compartments.single.capacity, 60);
    expect(find.text('Interior da maleta'), findsOneWidget);
  });

  testWidgets('arrastar move o item de um bolso para outro', (tester) async {
    await _phone(tester);
    final store = _store();
    final bag = store.addBag('Teste');
    final keys = store.addItem(bag, name: 'Chaves', kind: 'chaves');
    expect(keys.compId, 'f1');
    await tester.pumpWidget(MaletaApp(store: store));
    await tester.tap(find.text('Teste'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('toggleView')));
    await tester.pumpAndSettle();

    final tile = _tileOf('Chaves');
    final cell = tester.getSize(tile).width + 2;
    await _dragTo(tester, tile, 'base', 2, 1, cell);
    expect([keys.compId, keys.x, keys.y], ['base', 2, 1]);
  });

  testWidgets('soltar em lugar ocupado não move o item', (tester) async {
    await _phone(tester);
    final store = _store();
    final bag = store.addBag('Teste');
    final deck = store.addItem(bag, name: 'Steam Deck', w: 2, h: 4, kind: 'steam_deck');
    final phone = store.addItem(bag, name: 'Celular', w: 2, h: 3, kind: 'celular');
    expect([phone.compId, phone.x], ['base', 2]);
    await tester.pumpWidget(MaletaApp(store: store));
    await tester.tap(find.text('Teste'));
    await tester.pumpAndSettle();

    final tile = _tileOf('Celular');
    final cell = (tester.getSize(tile).width + 2) / 2;
    await _dragTo(tester, tile, 'base', 1, 0, cell);
    expect([phone.compId, phone.x, phone.y], ['base', 2, 0]);
    expect(deck.x, 0);
  });

  testWidgets('busca encontra o item e abre a bolsa certa', (tester) async {
    await _phone(tester);
    final store = _store();
    store.addExample();
    final outra = store.addBag('Pochete');
    store.addItem(outra, name: 'Protetor solar', category: 'higiene');
    await tester.pumpWidget(MaletaApp(store: store));

    await tester.tap(find.byTooltip('Procurar item'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('searchField')), 'protetor');
    await tester.pumpAndSettle();
    expect(find.textContaining('Pochete · Compartimento principal'), findsOneWidget);

    await tester.tap(find.text('Protetor solar'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Pochete'), findsOneWidget);
    expect(find.text('Girar'), findsOneWidget, reason: 'item encontrado vem selecionado');
  });
}
