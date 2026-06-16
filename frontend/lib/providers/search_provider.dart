import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/wine.dart';
import '../models/wine_match.dart';
import 'action_notifier.dart';
import 'api_provider.dart';

final queryParoleChiaveProvider = NotifierProvider<StringNotifier, String>(
  StringNotifier.new,
);

final querySemanticaProvider = NotifierProvider<StringNotifier, String>(
  StringNotifier.new,
);


final risultatiParoleChiaveProvider = FutureProvider.autoDispose<List<Vino>>((
  ref,
) async {
  final q = ref.watch(queryParoleChiaveProvider);
  if (q.trim().isEmpty) return [];
  return ref.watch(apiProvider).cercaPerParoleChiave(q.trim());
});

final risultatiSemanticiProvider = FutureProvider.autoDispose<List<VinoSimile>>(
  (ref) async {
    final q = ref.watch(querySemanticaProvider);
    if (q.trim().isEmpty) return [];
    return ref.watch(apiProvider).cercaSemantica(q.trim());
  },
);
