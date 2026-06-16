import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../app/theme.dart';
import '../models/api_exception.dart';
import '../models/caratteristiche.dart';
import '../models/wine.dart';
import '../providers/api_provider.dart';
import '../providers/catalog_provider.dart';
import '../providers/detail_provider.dart';
import '../widgets/async_state_view.dart';

class SchermataFormVino extends ConsumerWidget {
  final String? id;
  const SchermataFormVino({super.key, this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (id == null) {
      return const _FormVino(esistente: null);
    }
    final detail = ref.watch(dettaglioVinoProvider(id!));
    return VistaStatoAsync<Vino>(
      value: detail,
      onRetry: () => ref.invalidate(dettaglioVinoProvider(id!)),
      data: (vino) => _FormVino(esistente: vino),
    );
  }
}

class _FormVino extends ConsumerStatefulWidget {
  final Vino? esistente;
  const _FormVino({required this.esistente});
  @override
  ConsumerState<_FormVino> createState() => _FormVinoState();
}

class _FormVinoState extends ConsumerState<_FormVino> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _c;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final w = widget.esistente;
    final car = w?.caratteristiche;
    _c = {
      'nome': TextEditingController(text: w?.nome ?? ''),
      'produttore': TextEditingController(text: w?.produttore ?? ''),
      'annata': TextEditingController(text: w?.annata?.toString() ?? ''),
      'cantina': TextEditingController(text: w?.cantina ?? ''),
      'denominazione': TextEditingController(text: w?.denominazione ?? ''),
      'regione': TextEditingController(text: w?.regione ?? ''),
      'vitigno': TextEditingController(text: w?.vitigno ?? ''),
      'descrizione': TextEditingController(text: w?.descrizione ?? ''),
      'prezzo': TextEditingController(text: w?.prezzo?.toString() ?? ''),
      'disponibilita':
          TextEditingController(text: w?.disponibilita?.toString() ?? ''),
      'immagine_url': TextEditingController(text: w?.immagineUrl ?? ''),
      'corpo': TextEditingController(text: car?.corpo ?? ''),
      'acidita': TextEditingController(text: car?.acidita ?? ''),
      'tannini': TextEditingController(text: car?.tannini ?? ''),
      'dolcezza': TextEditingController(text: car?.dolcezza ?? ''),
      'note': TextEditingController(text: car?.note ?? ''),
    };
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  String? _testo(String key) {
    final v = _c[key]!.text.trim();
    return v.isEmpty ? null : v;
  }

  // toJson() omette i null, ma per cancellare un campo il backend vuole un null
  // ESPLICITO nel PUT: aggiungo null per i campi che prima erano valorizzati e ora sono vuoti
  Map<String, dynamic> _updatesConCancellazioni(VinoCrea payload) {
    final updates = payload.toJson();
    final w = widget.esistente!;
    final precedenti = <String, Object?>{
      'produttore': w.produttore,
      'annata': w.annata,
      'cantina': w.cantina,
      'denominazione': w.denominazione,
      'regione': w.regione,
      'vitigno': w.vitigno,
      'descrizione': w.descrizione,
      'prezzo': w.prezzo,
      'disponibilita': w.disponibilita,
      'immagine_url': w.immagineUrl,
      'caratteristiche_organolettiche': w.caratteristiche,
    };
    precedenti.forEach((campo, vecchio) {
      if (vecchio != null && !updates.containsKey(campo)) updates[campo] = null;
    });
    return updates;
  }

  Future<void> _salva() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final caratteristiche = Caratteristiche(
      corpo: _testo('corpo'),
      acidita: _testo('acidita'),
      tannini: _testo('tannini'),
      dolcezza: _testo('dolcezza'),
      note: _testo('note'),
    );
    final payload = VinoCrea(
      nome: _c['nome']!.text.trim(),
      produttore: _testo('produttore'),
      annata: int.tryParse(_c['annata']!.text.trim()),
      cantina: _testo('cantina'),
      denominazione: _testo('denominazione'),
      regione: _testo('regione'),
      vitigno: _testo('vitigno'),
      descrizione: _testo('descrizione'),
      prezzo: double.tryParse(
          _c['prezzo']!.text.trim().replaceAll(',', '.')),
      disponibilita: int.tryParse(_c['disponibilita']!.text.trim()),
      immagineUrl: _testo('immagine_url'),
      caratteristiche: caratteristiche.isEmpty ? null : caratteristiche,
    );
    try {
      final api = ref.read(apiProvider);
      final Vino salvato;
      if (widget.esistente == null) {
        salvato = await api.createWine(payload);
      } else {
        salvato = await api.updateWine(
            widget.esistente!.id, _updatesConCancellazioni(payload));
        ref.invalidate(dettaglioVinoProvider(widget.esistente!.id));
      }
      ref.invalidate(catalogoProvider);
      if (mounted) context.go('/vino/${salvato.id}');
    } catch (e) {
      // mostro il motivo vero (es. "annata: deve essere ≥ 1900"), non il prefisso tecnico
      final motivo = e is ApiException ? e.message : '$e';
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(
            content: Text('Salvataggio fallito — $motivo'),
            backgroundColor: Theme.of(context).colorScheme.error,
            duration: const Duration(seconds: 6),
          ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _campo(String key, String label,
          {bool required = false,
          bool intero = false,
          bool decimale = false,
          TextInputType? type,
          int maxLines = 1}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: _c[key],
          keyboardType: type,
          maxLines: maxLines,
          decoration: InputDecoration(labelText: label),
          // senza questi check i valori non numerici venivano scartati in silenzio da tryParse
          validator: (v) {
            final t = v?.trim() ?? '';
            if (required && t.isEmpty) return 'Campo obbligatorio';
            if (intero && t.isNotEmpty && int.tryParse(t) == null) {
              return 'Deve essere un numero intero';
            }
            if (decimale && t.isNotEmpty && double.tryParse(t.replaceAll(',', '.')) == null) {
              return 'Deve essere un numero';
            }
            return null;
          },
        ),
      );

  // sezione con titolo headlineMedium e campi in un container tonale
  Widget _sezione(BuildContext context, String titolo, List<Widget> campi) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titolo, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 2),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: campi,
            ),
          ),
          const SizedBox(height: 20),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final inModifica = widget.esistente != null;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 28, 28, 0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // eyebrow + titolo pagina
                      Text('SCHEDA',
                          style: Theme.of(context).textTheme.labelSmall),
                      const SizedBox(height: 4),
                      Text(inModifica ? 'Modifica vino' : 'Nuovo vino',
                          style: Theme.of(context).textTheme.displaySmall),
                      const SizedBox(height: 24),

                      _sezione(context, 'Anagrafica', [
                        _campo('nome', 'Nome *', required: true),
                        _campo('produttore', 'Produttore'),
                        _campo('cantina', 'Cantina'),
                        _campo('annata', 'Annata', intero: true, type: TextInputType.number),
                      ]),

                      _sezione(context, 'Provenienza', [
                        _campo('regione', 'Regione'),
                        _campo('denominazione',
                            'Denominazione (DOCG, DOC, IGT…)'),
                        _campo('vitigno', 'Vitigno'),
                      ]),

                      _sezione(context, 'Commerciale', [
                        _campo('prezzo', 'Prezzo (EUR)',
                            decimale: true, type: TextInputType.number),
                        _campo('disponibilita', 'Disponibilità',
                            intero: true, type: TextInputType.number),
                        _campo('immagine_url', 'URL immagine'),
                      ]),

                      _sezione(context, 'Descrizione', [
                        _campo('descrizione', 'Descrizione', maxLines: 4),
                      ]),

                      _sezione(context, 'Caratteristiche organolettiche', [
                        _campo('corpo', 'Corpo'),
                        _campo('acidita', 'Acidità'),
                        _campo('tannini', 'Tannini'),
                        _campo('dolcezza', 'Dolcezza'),
                        _campo('note', 'Note', maxLines: 2),
                      ]),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // barra azioni fissa: sempre visibile indipendentemente dallo scroll
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            // stessa colonna a 720 e allineata a sinistra del form sopra,
            // così i pulsanti non si staccano dai campi su schermi larghi
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Row(
                  children: [
                    FilledButton(
                      onPressed: _saving ? null : _salva,
                      child: Text(_saving ? 'Salvataggio…' : 'Salva'),
                    ),
                    const SizedBox(width: 12),
                    TextButton(
                      onPressed: () => context.go(
                          inModifica
                              ? '/vino/${widget.esistente!.id}'
                              : '/catalogo'),
                      child: const Text('Annulla'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
