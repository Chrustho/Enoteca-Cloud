import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/similarity_comparison.dart';
import 'api_provider.dart';

final confrontoProvider = FutureProvider.autoDispose
    .family<ConfrontoSimilarita, String>((ref, id) async {
  return ref.watch(apiProvider).confrontaSimilarita(id);
});
