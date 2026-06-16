import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../app/formatters.dart';
import '../app/theme.dart';
import '../models/api_exception.dart';
import '../models/wine.dart';
import '../models/wine_match.dart';
import '../providers/api_provider.dart';
import '../providers/ai_provider.dart';
import '../providers/catalog_provider.dart';
import '../providers/compare_provider.dart';
import '../providers/detail_provider.dart';
import '../widgets/async_state_view.dart';
import '../app/wine_gradient.dart';

class SchermataDettaglio extends ConsumerWidget {
  final String id;
  const SchermataDettaglio({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(dettaglioVinoProvider(id));
    return VistaStatoAsync<Vino>(
      value: detail,
      onRetry: () => ref.invalidate(dettaglioVinoProvider(id)),
      data: (vino) => _CorpoDettaglio(vino: vino),
    );
  }
}

class _CorpoDettaglio extends ConsumerWidget {
  final Vino vino;
  const _CorpoDettaglio({required this.vino});

  // uso il context del builder del dialog: showDialog monta il dialog sul root
  // navigator, quindi devo poppare quello, non il navigator (annidato) della pagina
  // — altrimenti go_router toglie la pagina del vino dallo stack e l'app va in crash.
  Future<void> _elimina(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminare il vino?'),
        content: Text('"${vino.nome}" verrà rimosso dal catalogo.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annulla'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(apiProvider).deleteWine(vino.id);
      ref.invalidate(catalogoProvider);
      if (context.mounted) context.go('/catalogo');
    } catch (e) {
      // come nel form: mostro il messaggio dell'errore, non il toString tecnico
      final motivo = e is ApiException ? e.message : '$e';
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Eliminazione fallita — $motivo')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => context.go('/catalogo'),
                  icon: const Icon(Icons.arrow_back, color: AppColors.muted),
                  label: const Text('Catalogo'),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => context.go('/vino/${vino.id}/modifica'),
                  icon: const Icon(Icons.edit, color: AppColors.gold),
                  label: const Text('Modifica'),
                ),
                TextButton.icon(
                  onPressed: () => _elimina(context, ref),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.terracotta,
                  ),
                  label: const Text('Elimina'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 220,
                width: double.infinity,
                decoration: BoxDecoration(gradient: gradienteVino(vino.nome)),
              ),
            ),
            const SizedBox(height: 20),
            Text(vino.nome, style: Theme.of(context).textTheme.displaySmall),
            const SizedBox(height: 6),
            Text(
              [
                if (vino.produttore != null) vino.produttore!,
                if (vino.annata != null) '${vino.annata}',
                if (vino.denominazione != null) vino.denominazione!,
                if (vino.regione != null) vino.regione!,
              ].join(' · '),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            if (vino.prezzo != null)
              Text(
                euro.format(vino.prezzo),
                style: Theme.of(
                  context,
                ).textTheme.displaySmall?.copyWith(color: AppColors.gold),
              ),
            if (vino.disponibilita != null)
              Text(
                'Disponibilità: ${vino.disponibilita}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            if (vino.descrizione != null) ...[
              const SizedBox(height: 16),
              Text(
                vino.descrizione!,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            if (vino.caratteristiche != null &&
                !vino.caratteristiche!.isEmpty) ...[
              const SizedBox(height: 20),
              _Caratteristiche(vino: vino),
            ],
            const SizedBox(height: 28),
            _SezioneSimili(id: vino.id),
            const SizedBox(height: 28),
            _SezioneAbbinamenti(id: vino.id),
            const SizedBox(height: 28),
            _SezioneConfronto(id: vino.id),
            // i timestamp arrivano da Firestore: utili in demo per mostrare che update_wine li aggiorna
            if (vino.creatoIl != null || vino.aggiornatoIl != null) ...[
              const SizedBox(height: 24),
              Text(
                [
                  if (vino.creatoIl != null)
                    'Creato il ${dataBreve.format(vino.creatoIl!)}',
                  if (vino.aggiornatoIl != null)
                    'aggiornato il ${dataBreve.format(vino.aggiornatoIl!)}',
                ].join(' · '),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Caratteristiche extends StatelessWidget {
  final Vino vino;
  const _Caratteristiche({required this.vino});
  @override
  Widget build(BuildContext context) {
    final c = vino.caratteristiche!;
    final entries = <(String, String?)>[
      ('Corpo', c.corpo),
      ('Acidità', c.acidita),
      ('Tannini', c.tannini),
      ('Dolcezza', c.dolcezza),
      ('Note', c.note),
    ].where((e) => e.$2 != null).toList();
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final e in entries) Chip(label: Text('${e.$1}: ${e.$2}')),
      ],
    );
  }
}

// titoletto delle sezioni AI, con l'iconcina oro
class _IntestazioneAi extends StatelessWidget {
  final String text;
  const _IntestazioneAi(this.text);
  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Icon(Icons.auto_awesome, color: AppColors.terracotta, size: 20),
      const SizedBox(width: 8),
      Text(text, style: Theme.of(context).textTheme.headlineMedium),
    ],
  );
}

class _SezioneSimili extends ConsumerWidget {
  final String id;
  const _SezioneSimili({required this.id});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final similar = ref.watch(similiProvider(id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _IntestazioneAi('Vini simili'),
        const SizedBox(height: 12),
        similar.when(
          loading: () => const LinearProgressIndicator(color: AppColors.gold),
          // se l'AI non risponde non rompo la pagina: mostro un avviso e basta
          error: (_, _) => Text(
            'Suggerimenti non disponibili al momento.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          data: (resp) {
            if (resp.simili.isEmpty) {
              return Text(
                'Nessun vino simile trovato.',
                style: Theme.of(context).textTheme.bodySmall,
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (resp.spiegazione.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      resp.spiegazione,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final m in resp.simili)
                      ActionChip(
                        avatar: const Icon(
                          Icons.wine_bar,
                          size: 16,
                          color: AppColors.gold,
                        ),
                        label: Text(m.vino.nome),
                        onPressed: () => context.go('/vino/${m.vino.id}'),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SezioneAbbinamenti extends ConsumerWidget {
  final String id;
  const _SezioneAbbinamenti({required this.id});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pairings = ref.watch(abbinamentiProvider(id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _IntestazioneAi('Abbinamenti cibo-vino'),
        const SizedBox(height: 12),
        pairings.when(
          loading: () => const LinearProgressIndicator(color: AppColors.gold),
          error: (_, _) => Text(
            'Abbinamenti non disponibili al momento.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          data: (resp) {
            if (resp.abbinamenti.isEmpty) {
              return Text(
                'Nessun abbinamento suggerito.',
                style: Theme.of(context).textTheme.bodySmall,
              );
            }
            return Column(
              children: [
                for (final p in resp.abbinamenti)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.restaurant,
                      color: AppColors.terracotta,
                    ),
                    title: Text(p.piatto),
                    subtitle: Text(p.motivazione),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SezioneConfronto extends ConsumerWidget {
  final String id;
  const _SezioneConfronto({required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cmp = ref.watch(confrontoProvider(id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _IntestazioneAi('Lessicale vs semantico'),
        const SizedBox(height: 6),
        Text(
          'Stessi "vini simili" calcolati in due modi: per parole in comune '
          '(TF-IDF) e per significato (embedding). In comune = analogie, '
          'esclusivi = differenze.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        cmp.when(
          loading: () => const LinearProgressIndicator(color: AppColors.gold),
          error: (_, _) => Text(
            'Confronto non disponibile al momento.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          data: (c) {
            if (c.semantici.isEmpty && c.lessicali.isEmpty) {
              return Text(
                'Nessun confronto disponibile per questo vino.',
                style: Theme.of(context).textTheme.bodySmall,
              );
            }
            final idCondivisi = c.condivisi.toSet();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sovrapposizione: ${(c.sovrapposizione * 100).round()}%',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _ColonnaConfronto(
                        titolo: 'Semantico · Gemini',
                        corrispondenze: c.semantici,
                        idCondivisi: idCondivisi,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _ColonnaConfronto(
                        titolo: 'Lessicale · Backend (scikit-learn)',
                        corrispondenze: c.lessicali,
                        idCondivisi: idCondivisi,
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ColonnaConfronto extends StatelessWidget {
  final String titolo;
  final List<VinoSimile> corrispondenze;
  final Set<String> idCondivisi;
  const _ColonnaConfronto({
    required this.titolo,
    required this.corrispondenze,
    required this.idCondivisi,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titolo.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall,
        ),
        const SizedBox(height: 8),
        if (corrispondenze.isEmpty)
          Text('—', style: Theme.of(context).textTheme.bodySmall),
        for (final m in corrispondenze)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Icon(
                  idCondivisi.contains(m.vino.id) ? Icons.link : Icons.remove,
                  size: 14,
                  color: idCondivisi.contains(m.vino.id)
                      ? AppColors.gold
                      : AppColors.muted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    m.vino.nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: idCondivisi.contains(m.vino.id)
                          ? AppColors.cream
                          : AppColors.muted,
                    ),
                  ),
                ),
                Text(
                  '${(m.punteggio * 100).round()}%',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
