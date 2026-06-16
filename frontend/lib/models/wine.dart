import 'caratteristiche.dart';

class Vino {
  final String id;
  final String nome;
  final String? produttore;
  final int? annata;
  final String? cantina;
  final String? denominazione;
  final String? regione;
  final String? vitigno;
  final String? descrizione;
  final double? prezzo;
  final int? disponibilita;
  final String? immagineUrl;
  final Caratteristiche? caratteristiche;
  final DateTime? creatoIl;
  final DateTime? aggiornatoIl;

  const Vino({
    required this.id,
    required this.nome,
    this.produttore,
    this.annata,
    this.cantina,
    this.denominazione,
    this.regione,
    this.vitigno,
    this.descrizione,
    this.prezzo,
    this.disponibilita,
    this.immagineUrl,
    this.caratteristiche,
    this.creatoIl,
    this.aggiornatoIl,
  });

  factory Vino.fromJson(Map<String, dynamic> json) {
    final c = json['caratteristiche_organolettiche'];
    return Vino(
      id: json['id'] as String,
      nome: json['nome'] as String,
      produttore: json['produttore'] as String?,
      annata: (json['annata'] as num?)?.toInt(),
      cantina: json['cantina'] as String?,
      denominazione: json['denominazione'] as String?,
      regione: json['regione'] as String?,
      vitigno: json['vitigno'] as String?,
      descrizione: json['descrizione'] as String?,
      prezzo: (json['prezzo'] as num?)?.toDouble(),
      disponibilita: (json['disponibilita'] as num?)?.toInt(),
      immagineUrl: json['immagine_url'] as String?,
      caratteristiche:
          c == null ? null : Caratteristiche.fromJson(c as Map<String, dynamic>),
      creatoIl: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
      aggiornatoIl: json['updated_at'] == null
          ? null
          : DateTime.parse(json['updated_at'] as String),
    );
  }
}

// Payload per creazione e aggiornamento: toJson omette i null così il PUT aggiorna solo i campi contententi valori non nulli
class VinoCrea {
  final String nome;
  final String? produttore;
  final int? annata;
  final String? cantina;
  final String? denominazione;
  final String? regione;
  final String? vitigno;
  final String? descrizione;
  final double? prezzo;
  final int? disponibilita;
  final String? immagineUrl;
  final Caratteristiche? caratteristiche;

  const VinoCrea({
    required this.nome,
    this.produttore,
    this.annata,
    this.cantina,
    this.denominazione,
    this.regione,
    this.vitigno,
    this.descrizione,
    this.prezzo,
    this.disponibilita,
    this.immagineUrl,
    this.caratteristiche,
  });

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'nome': nome,
      'produttore': produttore,
      'annata': annata,
      'cantina': cantina,
      'denominazione': denominazione,
      'regione': regione,
      'vitigno': vitigno,
      'descrizione': descrizione,
      'prezzo': prezzo,
      'disponibilita': disponibilita,
      'immagine_url': immagineUrl,
      'caratteristiche_organolettiche':
          (caratteristiche == null || caratteristiche!.isEmpty)
              ? null
              : caratteristiche!.toJson(),
    };
    map.removeWhere((_, v) => v == null);
    return map;
  }
}
