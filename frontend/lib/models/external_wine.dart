class InfoVinoEsterno {
  final String nome;
  final String? descrizione;
  final String url;
  final String fonte;

  const InfoVinoEsterno({
    required this.nome,
    this.descrizione,
    required this.url,
    this.fonte = 'wikidata',
  });

  factory InfoVinoEsterno.fromJson(Map<String, dynamic> json) =>
      InfoVinoEsterno(
        nome: json['nome'] as String,
        descrizione: json['descrizione'] as String?,
        url: json['url'] as String,
        fonte: (json['fonte'] ?? 'wikidata') as String,
      );
}
