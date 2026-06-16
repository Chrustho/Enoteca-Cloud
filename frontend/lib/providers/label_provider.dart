import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/label_search.dart';
import 'action_notifier.dart';
import 'api_provider.dart';

final risultatoEtichettaProvider =
    NotifierProvider<
      ActionNotifier<RisultatoRicercaEtichetta>,
      AsyncValue<RisultatoRicercaEtichetta>?
    >(ActionNotifier.new);

Future<void> eseguiRicercaEtichetta(
  WidgetRef ref, {
  required List<int> bytes,
  required String filename,
}) => executeAction(
  ref,
  risultatoEtichettaProvider,
  () =>
      ref.read(apiProvider).cercaPerEtichetta(bytes: bytes, filename: filename),
);
