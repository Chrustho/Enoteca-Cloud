import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/wine.dart';
import 'api_provider.dart';

final dettaglioVinoProvider =
    FutureProvider.autoDispose.family<Vino, String>((ref, id) async {
  return ref.watch(apiProvider).getWine(id);
});
