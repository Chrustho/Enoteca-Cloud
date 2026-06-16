import 'package:go_router/go_router.dart';
import '../widgets/app_shell.dart';
import '../screens/catalog_screen.dart';
import '../screens/detail_screen.dart';
import '../screens/search_screen.dart';
import '../screens/label_search_screen.dart';
import '../screens/import_screen.dart';
import '../screens/wine_form_screen.dart';

// Router dell'intera app
final routerApp = GoRouter(
  initialLocation: '/catalogo',
  routes: [
    ShellRoute(
      builder: (context, state, child) => ShellApp(child: child),
      routes: [
        GoRoute(path: '/catalogo', builder: (_, _) => const SchermataCatalogo()),
        GoRoute(path: '/ricerca', builder: (_, _) => const SchermataRicerca()),
        GoRoute(path: '/etichetta', builder: (_, _) => const SchermataRicercaEtichetta()),
        GoRoute(path: '/import', builder: (_, _) => const SchermataImport()),
        GoRoute(path: '/vino/nuovo', builder: (_, _) => const SchermataFormVino()),
        GoRoute(
          path: '/vino/:id/modifica',
          builder: (_, s) => SchermataFormVino(id: s.pathParameters['id']),
        ),
        GoRoute(
          path: '/vino/:id',
          builder: (_, s) => SchermataDettaglio(id: s.pathParameters['id']!),
        ),
      ],
    ),
  ],
);
