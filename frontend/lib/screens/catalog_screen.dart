import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../app/theme.dart';
import '../providers/action_notifier.dart';
import '../providers/catalog_provider.dart';
import '../widgets/async_state_view.dart';
import '../widgets/filter_chips.dart';
import '../widgets/wine_card.dart';

class SchermataCatalogo extends ConsumerWidget {
  const SchermataCatalogo({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogoProvider);
    final q = ref.watch(queryCatalogoProvider);
    final denso = ref.watch(_densoProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/vino/nuovo'),
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.background,
        icon: const Icon(Icons.add),
        label: const Text('Nuovo vino'),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('LA CANTINA', style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 4),
            Text('Catalogo', style: Theme.of(context).textTheme.displaySmall),
            const SizedBox(height: 14),
            Row(
              children: [
                // Align dentro Expanded: l'Expanded prende la cella, l'Align tiene il
                // campo a sinistra e il ConstrainedBox lo limita davvero a 440 (senza
                // Align l'Expanded annullerebbe il maxWidth).
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: TextField(
                        onChanged: (v) =>
                            ref.read(queryCatalogoProvider.notifier).set(v),
                        decoration: const InputDecoration(
                          isDense: true,
                          hintText:
                              'Filtra il catalogo per nome, cantina, vitigno…',
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.grid_view),
                      label: Text('Griglia'),
                    ),
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.view_agenda_outlined),
                      label: Text('Comode'),
                    ),
                  ],
                  selected: {denso},
                  onSelectionChanged: (s) =>
                      ref.read(_densoProvider.notifier).set(s.first),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const FilterChipsCatalogo(),
            const SizedBox(height: 18),
            Expanded(
              child: VistaStatoAsync(
                value: catalog,
                // ref.nvalidate forza la distruzione e il ricalcolo di un provider
                onRetry: () => ref.invalidate(catalogoProvider),
                data: (list) {
                  final vini = filtraPerTesto(list.elementi, q);
                  if (vini.isEmpty) {
                    return const Center(
                      child: Text('Nessun vino in catalogo.'),
                    );
                  }
                  return GridView.builder(
                    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: denso ? 340 : 280,
                      mainAxisExtent:
                          304, // altezza SchedaVino (gradiente 140 + corpo): sotto andava in overflow
                      crossAxisSpacing: 18,
                      mainAxisSpacing: 18,
                    ),
                    itemCount: vini.length,
                    itemBuilder: (_, i) => SchedaVino(
                      vino: vini[i],
                      onTap: () => context.go('/vino/${vini[i].id}'),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// densita' griglia (false = compatta, true = card piu' larghe). Locale alla schermata.
// Riverpod 3.x: niente StateProvider -> Notifier.
final _densoProvider = NotifierProvider<BoolNotifier, bool>(BoolNotifier.new);
