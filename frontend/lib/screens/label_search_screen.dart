import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app/theme.dart';
import '../models/label_search.dart';
import '../providers/label_provider.dart';
import '../providers/external_provider.dart';
import '../widgets/async_state_view.dart';

// Wikidata cerca per label di entità: l'OCR grezzo (multi-riga) non matcha mai.
// Mando solo i termini salienti: il vino identificato se affidabile, altrimenti
// le prime righe significative dell'etichetta.
String _queryWikidata(RisultatoRicercaEtichetta res) {
  if (res.candidati.isNotEmpty && !res.matchIncerto) {
    final w = res.candidati.first.vino;
    final v = w.vitigno;
    // il vitigno aiuta i vini dal nome di fantasia, ma non se è già nel nome (es. "Nero d'Avola")
    final addVitigno =
        v != null && !w.nome.toLowerCase().contains(v.toLowerCase());
    return [w.nome, if (addVitigno) v].join(' ');
  }
  final lines = res.testoOcr
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.length > 2)
      .toList();
  return lines.take(2).join(' ');
}

// apre l'URL esterno (Wikidata): su web nuova scheda (_blank), altrimenti browser di sistema.
Future<void> _apriUrl(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  await launchUrl(uri, webOnlyWindowName: '_blank');
}

class SchermataRicercaEtichetta extends ConsumerWidget {
  const SchermataRicercaEtichetta({super.key});

  Future<void> _scegli(WidgetRef ref) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    await eseguiRicercaEtichetta(ref, bytes: bytes, filename: file.name);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(risultatoEtichettaProvider);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ETICHETTA',
              style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 4),
          Text('Ricerca per etichetta',
              style: Theme.of(context).textTheme.displaySmall),
          const SizedBox(height: 8),
          Text(
              'Carica la foto di un\'etichetta: il testo viene letto via OCR e confrontato col catalogo.',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
          FilledButton.tonalIcon(
            onPressed: () => _scegli(ref),
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('Scegli immagine'),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: result == null
                ? const Center(child: Text('Nessuna ricerca effettuata.'))
                : VistaStatoAsync(
                    value: result,
                    data: (res) {
                      return ListView(
                        children: [
                          if (res.matchIncerto)
                            Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceContainer,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: AppColors.gold
                                        .withValues(alpha: 0.5)),
                              ),
                              child: const Text(
                                  'Match incerto: nessun candidato supera la soglia. Mostro i più vicini.'),
                            ),
                          if (res.testoOcr.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text('Testo letto: "${res.testoOcr}"',
                                  style:
                                      Theme.of(context).textTheme.bodySmall),
                            ),
                          if (res.candidati.isEmpty)
                            const Text('Nessun candidato trovato.'),
                          for (final c in res.candidati)
                            Card(
                              child: ListTile(
                                leading: const Icon(Icons.wine_bar,
                                    color: AppColors.gold),
                                title: Text(c.vino.nome),
                                subtitle: Text(
                                    'fuzzy ${(c.punteggioFuzzy * 100).round()}% · semantico ${(c.punteggioSemantico * 100).round()}%'),
                                trailing: Text(
                                    '${(c.punteggio * 100).round()}%',
                                    style: const TextStyle(
                                        color: AppColors.gold)),
                                onTap: () =>
                                    context.go('/vino/${c.vino.id}'),
                              ),
                            ),
                          // sempre disponibile quando c'è del testo: la ricerca online
                          // ha senso anche con un buon match locale (arricchisce i dati)
                          if (res.testoOcr.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  eseguiRicercaWikidata(ref, _queryWikidata(res)),
                              icon: const Icon(Icons.travel_explore),
                              label: const Text('Cerca online (Wikidata)'),
                            ),
                            const _RisultatiWikidata(),
                          ],
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// Mostra i risultati della ricerca online Wikidata (sotto i candidati locali).
class _RisultatiWikidata extends ConsumerWidget {
  const _RisultatiWikidata();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final res = ref.watch(risultatoWikidataProvider);
    if (res == null) return const SizedBox.shrink();
    return res.when(
      loading: () => const Padding(
        padding: EdgeInsets.only(top: 12),
        child: LinearProgressIndicator(color: AppColors.gold),
      ),
      error: (_, _) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text('Ricerca online non disponibile.',
            style: Theme.of(context).textTheme.bodySmall),
      ),
      data: (items) {
        if (items.isEmpty) {
          return Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text('Nessun risultato online.',
                style: Theme.of(context).textTheme.bodySmall),
          );
        }
        return Column(
          children: [
            const SizedBox(height: 8),
            for (final it in items)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.public, color: AppColors.gold),
                  title: Text(it.nome),
                  subtitle: Text(
                    [
                      if (it.descrizione != null) it.descrizione!,
                      it.url,
                    ].join('\n'),
                  ),
                  isThreeLine: it.descrizione != null,
                  // apre la pagina Wikidata in una nuova scheda (su web) / nel browser
                  trailing: it.url.isEmpty
                      ? null
                      : const Icon(Icons.open_in_new,
                          size: 18, color: AppColors.muted),
                  onTap: it.url.isEmpty ? null : () => _apriUrl(it.url),
                ),
              ),
          ],
        );
      },
    );
  }
}
