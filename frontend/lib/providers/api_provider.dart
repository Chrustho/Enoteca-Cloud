import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';

// Tutti i provider fanno riferimento a questo provider per le chiamate al backend
final apiProvider = Provider<ServizioApi>((ref) => ServizioApi.crea());
