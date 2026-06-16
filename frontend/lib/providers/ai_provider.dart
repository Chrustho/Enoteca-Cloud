import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ai.dart';
import 'api_provider.dart';


final similiProvider =
    FutureProvider.autoDispose.family<RispostaViniSimili, String>((ref, id) {
  return ref.watch(apiProvider).viniSimili(id);
});

final abbinamentiProvider =
    FutureProvider.autoDispose.family<RispostaAbbinamenti, String>((ref, id) {
  return ref.watch(apiProvider).abbinamentiVino(id);
});
