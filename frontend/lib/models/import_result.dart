class ErroreRigaImport {
  final int riga;
  final String motivo;
  const ErroreRigaImport({required this.riga, required this.motivo});

  factory ErroreRigaImport.fromJson(Map<String, dynamic> json) =>
      ErroreRigaImport(riga: json['row'] as int, motivo: json['reason'] as String);
}

class RisultatoImport {
  final int inseriti;
  final int scartati;
  final List<ErroreRigaImport> errori;

  const RisultatoImport({
    required this.inseriti,
    required this.scartati,
    required this.errori,
  });

  factory RisultatoImport.fromJson(Map<String, dynamic> json) => RisultatoImport(
        inseriti: json['inserted'] as int,
        scartati: json['skipped'] as int,
        errori: ((json['errors'] as List?) ?? [])
            .map((e) => ErroreRigaImport.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
