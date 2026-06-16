import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/wine.dart';
import '../models/wine_list.dart';
import 'action_notifier.dart';
import 'api_provider.dart';

class FiltriCatalogo {
  final String? cantina;
  final int? annata;
  final String? vitigno;
  final String? denominazione;
  final String? regione;
  const FiltriCatalogo({
    this.cantina,
    this.annata,
    this.vitigno,
    this.denominazione,
    this.regione,
  });
  bool get isEmpty =>
      cantina == null &&
      annata == null &&
      vitigno == null &&
      denominazione == null &&
      regione == null;

  static const _invariato = Object();

  FiltriCatalogo copyWith({
    Object? cantina = _invariato,
    Object? annata = _invariato,
    Object? vitigno = _invariato,
    Object? denominazione = _invariato,
    Object? regione = _invariato,
  }) => FiltriCatalogo(
    cantina: identical(cantina, _invariato) ? this.cantina : cantina as String?,
    annata: identical(annata, _invariato) ? this.annata : annata as int?,
    vitigno: identical(vitigno, _invariato) ? this.vitigno : vitigno as String?,
    denominazione: identical(denominazione, _invariato)
        ? this.denominazione
        : denominazione as String?,
    regione: identical(regione, _invariato) ? this.regione : regione as String?,
  );
}


class FiltriCatalogoNotifier extends Notifier<FiltriCatalogo> {
  @override
  FiltriCatalogo build() => const FiltriCatalogo();
  void update(FiltriCatalogo filtri) => state = filtri;
  void reset() => state = const FiltriCatalogo();
}

final filtriCatalogoProvider =
    NotifierProvider<FiltriCatalogoNotifier, FiltriCatalogo>(
      FiltriCatalogoNotifier.new,
    );

final catalogoProvider = FutureProvider.autoDispose<ElencoVini>((ref) async {
  final api = ref.watch(apiProvider);
  final f = ref.watch(filtriCatalogoProvider);
  return api.listWines(
    limit: 100,
    cantina: f.cantina,
    annata: f.annata,
    vitigno: f.vitigno,
    denominazione: f.denominazione,
    regione: f.regione,
  );
});


final catalogoCompletoProvider = FutureProvider.autoDispose<ElencoVini>((
  ref,
) async {
  if (ref.watch(filtriCatalogoProvider).isEmpty) {
    return ref.watch(catalogoProvider.future);
  }
  return ref.watch(apiProvider).listWines(limit: 100);
});

final queryCatalogoProvider = NotifierProvider<StringNotifier, String>(
  StringNotifier.new,
);

List<String> facetValori(List<Vino> vini, String? Function(Vino) campo) {
  final set = <String>{};
  for (final v in vini) {
    final x = campo(v);
    if (x != null && x.trim().isNotEmpty) set.add(x.trim());
  }
  final lista = set.toList()..sort();
  return lista;
}

List<Vino> filtraPerTesto(List<Vino> vini, String q) {
  final t = q.trim().toLowerCase();
  if (t.isEmpty) return vini;
  return vini.where((v) {
    final blob = [
      v.nome,
      v.produttore,
      v.cantina,
      v.denominazione,
      v.regione,
      v.vitigno,
      v.annata?.toString(),
    ].whereType<String>().join(' ').toLowerCase();
    return blob.contains(t);
  }).toList();
}
