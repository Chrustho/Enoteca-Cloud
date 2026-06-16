import 'wine.dart';

class CorrispondenzaEtichetta {
  final Vino vino;
  final double punteggio;
  final double punteggioFuzzy;
  final double punteggioSemantico;

  const CorrispondenzaEtichetta({
    required this.vino,
    required this.punteggio,
    required this.punteggioFuzzy,
    required this.punteggioSemantico,
  });

  factory CorrispondenzaEtichetta.fromJson(Map<String, dynamic> json) =>
      CorrispondenzaEtichetta(
        vino: Vino.fromJson(json['wine'] as Map<String, dynamic>),
        punteggio: (json['score'] as num).toDouble(),
        punteggioFuzzy: (json['fuzzy_score'] as num).toDouble(),
        punteggioSemantico: (json['semantic_score'] as num).toDouble(),
      );
}

class RisultatoRicercaEtichetta {
  final List<CorrispondenzaEtichetta> candidati;
  final String testoOcr;
  final bool matchIncerto;

  const RisultatoRicercaEtichetta({
    required this.candidati,
    required this.testoOcr,
    required this.matchIncerto,
  });

  factory RisultatoRicercaEtichetta.fromJson(Map<String, dynamic> json) =>
      RisultatoRicercaEtichetta(
        candidati: (json['candidates'] as List)
            .map((e) => CorrispondenzaEtichetta.fromJson(e as Map<String, dynamic>))
            .toList(),
        testoOcr: json['ocr_text'] as String,
        matchIncerto: json['match_incerto'] as bool? ?? false,
      );
}
