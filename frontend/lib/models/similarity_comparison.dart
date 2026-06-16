import 'wine_match.dart';

class ConfrontoSimilarita {
  final List<VinoSimile> semantici;
  final List<VinoSimile> lessicali;
  final List<String> condivisi;
  final double sovrapposizione;

  const ConfrontoSimilarita({
    required this.semantici,
    required this.lessicali,
    required this.condivisi,
    required this.sovrapposizione,
  });

  factory ConfrontoSimilarita.fromJson(Map<String, dynamic> json) =>
      ConfrontoSimilarita(
        semantici: (json['semantic'] as List)
            .map((e) => VinoSimile.fromJson(e as Map<String, dynamic>))
            .toList(),
        lessicali: (json['lexical'] as List)
            .map((e) => VinoSimile.fromJson(e as Map<String, dynamic>))
            .toList(),
        condivisi:
            (json['condivisi'] as List).map((e) => e as String).toList(),
        sovrapposizione: (json['overlap'] as num).toDouble(),
      );
}
