import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../app/theme.dart';
import '../providers/action_notifier.dart';
import '../providers/search_provider.dart';
import '../widgets/async_state_view.dart';
import '../widgets/wine_card.dart';

// Riverpod 3.x: niente StateProvider -> Notifier.
final _modoSemanticoProvider = NotifierProvider<BoolNotifier, bool>(
  BoolNotifier.new,
);

class SchermataRicerca extends ConsumerWidget {
  const SchermataRicerca({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final semantico = ref.watch(_modoSemanticoProvider);
    return Material(
      color: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('CERCA', style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 4),
            Text('Ricerca', style: Theme.of(context).textTheme.displaySmall),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.search),
                  label: Text('Parole chiave'),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.auto_awesome),
                  label: Text('Semantica · AI'),
                ),
              ],
              selected: {semantico},
              onSelectionChanged: (s) =>
                  ref.read(_modoSemanticoProvider.notifier).set(s.first),
            ),
            const SizedBox(height: 16),
            TextField(
              decoration: InputDecoration(
                hintText: semantico
                    ? 'Es. "un rosso corposo per una grigliata invernale"'
                    : 'Nome, cantina, vitigno, denominazione, annata…',
                prefixIcon: Icon(semantico ? Icons.auto_awesome : Icons.search),
              ),
              onSubmitted: (v) => semantico
                  ? ref.read(querySemanticaProvider.notifier).set(v)
                  : ref.read(queryParoleChiaveProvider.notifier).set(v),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: semantico
                  ? const _RisSemantici()
                  : const _RisParoleChiave(),
            ),
          ],
        ),
      ),
    );
  }
}

class _RisParoleChiave extends ConsumerWidget {
  const _RisParoleChiave();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(queryParoleChiaveProvider);
    // Query vuota: nessuna ricerca ancora avviata
    if (query.trim().isEmpty) {
      return const Center(child: Text('Inizia a digitare per cercare.'));
    }
    final results = ref.watch(risultatiParoleChiaveProvider);
    return VistaStatoAsync(
      value: results,
      onRetry: () => ref.invalidate(risultatiParoleChiaveProvider),
      data: (wines) {
        if (wines.isEmpty) {
          return const Center(child: Text('Nessun risultato.'));
        }
        return GridView.builder(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 280,
            mainAxisExtent: 304,
            crossAxisSpacing: 18,
            mainAxisSpacing: 18,
          ),
          itemCount: wines.length,
          itemBuilder: (_, i) => SchedaVino(
            vino: wines[i],
            onTap: () => context.go('/vino/${wines[i].id}'),
          ),
        );
      },
    );
  }
}

class _RisSemantici extends ConsumerWidget {
  const _RisSemantici();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(querySemanticaProvider);
    // Query vuota: nessuna ricerca ancora avviata
    if (query.trim().isEmpty) {
      return const Center(child: Text('Inizia a digitare per cercare.'));
    }
    final results = ref.watch(risultatiSemanticiProvider);
    return VistaStatoAsync(
      value: results,
      onRetry: () => ref.invalidate(risultatiSemanticiProvider),
      data: (matches) {
        if (matches.isEmpty) {
          return const Center(child: Text('Nessun risultato.'));
        }
        return ListView.separated(
          itemCount: matches.length,
          separatorBuilder: (_, _) =>
              const Divider(height: 1, color: AppColors.border),
          itemBuilder: (_, i) {
            final m = matches[i];
            return ListTile(
              leading: const Icon(Icons.wine_bar, color: AppColors.gold),
              title: Text(m.vino.nome),
              subtitle: Text(
                [
                  if (m.vino.produttore != null) m.vino.produttore!,
                  if (m.vino.annata != null) '${m.vino.annata}',
                ].join(' · '),
              ),
              trailing: Text(
                '${(m.punteggio * 100).round()}%',
                style: const TextStyle(color: AppColors.gold),
              ),
              onTap: () => context.go('/vino/${m.vino.id}'),
            );
          },
        );
      },
    );
  }
}
