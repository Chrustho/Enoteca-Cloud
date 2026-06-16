import 'wine.dart';

class ElencoVini {
  final List<Vino> elementi;
  final int limite;
  final int offset;

  const ElencoVini({
    required this.elementi,
    required this.limite,
    required this.offset,
  });

  factory ElencoVini.fromJson(Map<String, dynamic> json) => ElencoVini(
        elementi: (json['items'] as List)
            .map((e) => Vino.fromJson(e as Map<String, dynamic>))
            .toList(),
        limite: json['limit'] as int,
        offset: json['offset'] as int,
      );
}
