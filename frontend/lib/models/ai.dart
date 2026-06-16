import 'wine_match.dart';

// In tutti i model riporto la stessa forma dei Model Pydantic definiti nel backend, con Flutter posso direttamente definire le operazioni di estrazione da JSON
class RispostaViniSimili {
  final List<VinoSimile> simili;
  final String spiegazione;

  const RispostaViniSimili({required this.simili, required this.spiegazione});

  factory RispostaViniSimili.fromJson(Map<String, dynamic> json) =>
      RispostaViniSimili(
        simili: (json['similar'] as List)
            .map((e) => VinoSimile.fromJson(e as Map<String, dynamic>))
            .toList(),
        spiegazione: json['explanation'] as String? ?? '',
      );
}

class Abbinamento {
  final String piatto;
  final String motivazione;
  const Abbinamento({required this.piatto, required this.motivazione});

  factory Abbinamento.fromJson(Map<String, dynamic> json) => Abbinamento(
        piatto: json['piatto'] as String,
        motivazione: json['motivazione'] as String,
      );
}

class RispostaAbbinamenti {
  final List<Abbinamento> abbinamenti;
  const RispostaAbbinamenti({required this.abbinamenti});

  factory RispostaAbbinamenti.fromJson(Map<String, dynamic> json) =>
      RispostaAbbinamenti(
        abbinamenti: (json['pairings'] as List)
            .map((e) => Abbinamento.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
