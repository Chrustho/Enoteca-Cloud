import 'wine.dart';

class VinoSimile {
  final Vino vino;
  final double punteggio;

  const VinoSimile({required this.vino, required this.punteggio});

  factory VinoSimile.fromJson(Map<String, dynamic> json) => VinoSimile(
        vino: Vino.fromJson(json['wine'] as Map<String, dynamic>),
        punteggio: (json['score'] as num).toDouble(),
      );
}
