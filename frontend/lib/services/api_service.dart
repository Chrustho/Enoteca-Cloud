import 'package:dio/dio.dart';

import '../config/env.dart';
import '../models/ai.dart';
import '../models/api_exception.dart';
import '../models/external_wine.dart';
import '../models/import_result.dart';
import '../models/label_search.dart';
import '../models/similarity_comparison.dart';
import '../models/wine.dart';
import '../models/wine_list.dart';
import '../models/wine_match.dart';

// Dio è il client HTTP standard di Dart in cui configuro una volta sola baseUrl e timeout
class ServizioApi {
  final Dio _dio;

  ServizioApi(this._dio);

  factory ServizioApi.crea() {
    final dio = Dio(BaseOptions(
      baseUrl: Ambiente.urlBaseApi,
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 60),
      receiveTimeout: const Duration(seconds: 60),
    ));
    return ServizioApi(dio);
  }

  Never _traduci(DioException e) {
    final dati = e.response?.data;
    if (dati is Map && dati['error'] is Map) {
      final err = dati['error'] as Map;
      throw ApiException(
        code: (err['code'] ?? 'internal_error').toString(),
        message: (err['message'] ?? 'Errore').toString(),
        statusCode: e.response?.statusCode,
      );
    }
    final stato = e.response?.statusCode;
    if (stato != null) {
      throw ApiException(
        code: 'http_$stato',
        message: 'Errore dal server ($stato).',
        statusCode: stato,
      );
    }
    throw const ApiException(
      code: 'network_error',
      message: 'Impossibile contattare il server. Verifica la connessione.',
    );
  }


  // ##### API CRUD #####


  Future<ElencoVini> listWines({
    int limit = 20,
    int offset = 0,
    String? cantina,
    int? annata,
    String? vitigno,
    String? denominazione,
    String? regione,
  }) async {
    try {
      final qp = <String, dynamic>{'limit': limit, 'offset': offset};
      if (cantina != null && cantina.isNotEmpty) qp['cantina'] = cantina;
      if (annata != null) qp['annata'] = annata;
      if (vitigno != null && vitigno.isNotEmpty) qp['vitigno'] = vitigno;
      if (denominazione != null && denominazione.isNotEmpty) qp['denominazione'] = denominazione;
      if (regione != null && regione.isNotEmpty) qp['regione'] = regione;
      final r = await _dio.get<Map<String, dynamic>>('/wines', queryParameters: qp);
      return ElencoVini.fromJson(r.data!);
    } on DioException catch (e) {
      _traduci(e);
    }
  }


  Future<Vino> getWine(String id) async {
    try {
      final r = await _dio.get<Map<String, dynamic>>('/wines/$id');
      return Vino.fromJson(r.data!);
    } on DioException catch (e) {
      _traduci(e);
    }
  }

  Future<Vino> createWine(VinoCrea payload) async {
    try {
      final r = await _dio.post<Map<String, dynamic>>('/wines', data: payload.toJson());
      return Vino.fromJson(r.data!);
    } on DioException catch (e) {
      _traduci(e);
    }
  }

  Future<Vino> updateWine(String id, Map<String, dynamic> updates) async {
    try {
      final r = await _dio.put<Map<String, dynamic>>('/wines/$id', data: updates);
      return Vino.fromJson(r.data!);
    } on DioException catch (e) {
      _traduci(e);
    }
  }

  Future<void> deleteWine(String id) async {
    try {
      await _dio.delete<void>('/wines/$id');
    } on DioException catch (e) {
      _traduci(e);
    }
  }

  Future<RisultatoImport> importWines({
    required List<int> bytes,
    required String filename,
  }) async {
    try {
      final form = FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: filename),
      });
      final r = await _dio.post<Map<String, dynamic>>('/wines/import', data: form);
      return RisultatoImport.fromJson(r.data!);
    } on DioException catch (e) {
      _traduci(e);
    }
  }

  // #### API RICERCA ####

  Future<List<Vino>> cercaPerParoleChiave(String q) async {
    try {
      final r = await _dio.get<List<dynamic>>('/search', queryParameters: {'q': q});
      return r.data!.map((e) => Vino.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      _traduci(e);
    }
  }

  Future<List<VinoSimile>> cercaSemantica(String query) async {
    try {
      final r = await _dio.post<List<dynamic>>('/search/semantic', data: {'query': query});
      return r.data!.map((e) => VinoSimile.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      _traduci(e);
    }
  }

  // Mando i byte della foto
  Future<RisultatoRicercaEtichetta> cercaPerEtichetta({
    required List<int> bytes,
    required String filename,
  }) async {
    try {
      final form = FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: filename),
      });
      final r = await _dio.post<Map<String, dynamic>>('/search/label', data: form);
      return RisultatoRicercaEtichetta.fromJson(r.data!);
    } on DioException catch (e) {
      _traduci(e);
    }
  }

  // #### API GEMINI e Wikidata ####

  Future<RispostaViniSimili> viniSimili(String id, {int k = 5}) async {
    try {
      final r = await _dio.get<Map<String, dynamic>>(
        '/wines/$id/similar',
        queryParameters: {'k': k},
      );
      return RispostaViniSimili.fromJson(r.data!);
    } on DioException catch (e) {
      _traduci(e);
    }
  }

  Future<RispostaAbbinamenti> abbinamentiVino(String id) async {
    try {
      final r = await _dio.post<Map<String, dynamic>>('/wines/$id/pairings');
      return RispostaAbbinamenti.fromJson(r.data!);
    } on DioException catch (e) {
      _traduci(e);
    }
  }

  Future<ConfrontoSimilarita> confrontaSimilarita(String id, {int k = 5}) async {
    try {
      final r = await _dio.get<Map<String, dynamic>>(
        '/wines/$id/similar/compare',
        queryParameters: {'k': k},
      );
      return ConfrontoSimilarita.fromJson(r.data!);
    } on DioException catch (e) {
      _traduci(e);
    }
  }

  Future<List<InfoVinoEsterno>> cercaWikidata(String q) async {
    try {
      final r = await _dio.get<List<dynamic>>(
        '/external/wikidata',
        queryParameters: {'q': q},
      );
      return r.data!
          .map((e) => InfoVinoEsterno.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      _traduci(e);
    }
  }
}
