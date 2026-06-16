class Caratteristiche {
  final String? corpo;
  final String? acidita;
  final String? tannini;
  final String? dolcezza;
  final String? note;

  const Caratteristiche({
    this.corpo,
    this.acidita,
    this.tannini,
    this.dolcezza,
    this.note,
  });

  factory Caratteristiche.fromJson(Map<String, dynamic> json) => Caratteristiche(
        corpo: json['corpo'] as String?,
        acidita: json['acidita'] as String?,
        tannini: json['tannini'] as String?,
        dolcezza: json['dolcezza'] as String?,
        note: json['note'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'corpo': corpo,
        'acidita': acidita,
        'tannini': tannini,
        'dolcezza': dolcezza,
        'note': note,
      };

  bool get isEmpty =>
      corpo == null && acidita == null && tannini == null && dolcezza == null && note == null;
}
