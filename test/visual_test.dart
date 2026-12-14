// Capturas para conferência visual (docs/*.png), com a fonte Roboto e os
// ícones reais do SDK do Flutter. Rode com:
// flutter test test/visual_test.dart --update-goldens --dart-define=CAPTURE=true
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maleta/main.dart';
import 'package:maleta/models/inventory.dart';
import 'package:maleta/models/item_catalog.dart';
import 'package:maleta/services/inventory_store.dart';
import 'package:material_ui/material_ui.dart';

const _capture = bool.fromEnvironment('CAPTURE');

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? r'C:\Walkman-tools\flutter';
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<ByteData> read(String name) async =>
      ByteData.sublistView(await File('$dir/$name').readAsBytes());
  final roboto = FontLoader('Roboto');
  for (final f in ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf', 'roboto-black.ttf']) {
    roboto.addFont(read(f));
  }
  await roboto.load();
  for (final family in ['MaterialIcons', 'packages/material_ui/MaterialIcons']) {
    await (FontLoader(family)..addFont(read('materialicons-regular.otf'))).load();
  }
}

Future<void> _phone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2280);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
}

Future<void> _shot(String name) =>
    expectLater(find.byType(MaletaApp), matchesGoldenFile('../docs/$name.png'));

void main() {
  setUpAll(() async {
    if (_capture) await _loadFonts();
  });

  testWidgets('telas principais', (tester) async {
    await _phone(tester);
    final empty = InventoryStore(Directory.systemTemp, persist: false);
    await tester.pumpWidget(MaletaApp(store: empty));
    await tester.pumpAndSettle();
    await _shot('inicio-vazio');

    final store = InventoryStore(Directory.systemTemp, persist: false)..addExample();
    final other = store.addBag('Maleta de viagem', layout: BagLayoutKind.maleta);
    for (final k in ['notebook', 'carteira', 'fone', 'chaves', 'garrafa']) {
      final p = ItemPreset.byKind(k)!;
      store.addItem(other, name: p.name, kind: k, category: p.category, w: p.w, h: p.h);
    }
    store.addItem(other, name: 'Crachá', category: 'documentos');
    await tester.pumpWidget(MaletaApp(store: store));
    await tester.pumpAndSettle();
    await _shot('bolsas');

    await tester.tap(find.text('Mochila Bagaggio').last);
    await tester.pumpAndSettle();
    await _shot('mochila');

    await tester.tap(find.byKey(const Key('tab-2')));
    await tester.pumpAndSettle();
    await _shot('mochila-frente');

    await tester.tap(find.byKey(const Key('toggleView')));
    await tester.pumpAndSettle();
    await _shot('mochila-inteira');
    await tester.tap(find.byKey(const Key('toggleView')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('tab-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byWidgetPredicate((w) => w is Semantics && (w.properties.label ?? '').startsWith('Tablet')).first);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await _shot('item-selecionado');

    await tester.tap(find.byKey(const Key('addItem')));
    await tester.pumpAndSettle();
    await _shot('guardar-item');

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MaletaApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maleta de viagem'));
    await tester.pumpAndSettle();
    await _shot('maleta');

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('newBag')));
    await tester.pumpAndSettle();
    await _shot('nova-bolsa');
  }, skip: !_capture);
}
