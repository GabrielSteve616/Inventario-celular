import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'screens/home_screen.dart';
import 'services/inventory_store.dart';
import 'theme/maleta_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final root = await getApplicationSupportDirectory();
  final store = InventoryStore(root);
  String? error;
  try {
    await store.load();
  } catch (e) {
    error = e.toString();
  }
  runApp(MaletaApp(store: store, startupError: error));
}

class MaletaApp extends StatelessWidget {
  const MaletaApp({super.key, required this.store, this.startupError});
  final InventoryStore store;
  final String? startupError;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Maleta',
    theme: Maleta.theme,
    builder: (context, child) => MaletaBackdrop(child: child ?? const SizedBox.shrink()),
    home: HomeScreen(store: store, startupError: startupError),
  );
}
