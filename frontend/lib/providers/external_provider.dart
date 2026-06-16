import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/external_wine.dart';
import 'action_notifier.dart';
import 'api_provider.dart';

final risultatoWikidataProvider =
    NotifierProvider<
      ActionNotifier<List<InfoVinoEsterno>>,
      AsyncValue<List<InfoVinoEsterno>>?
    >(ActionNotifier.new);

Future<void> eseguiRicercaWikidata(WidgetRef ref, String query) =>
    executeAction(
      ref,
      risultatoWikidataProvider,
      () => ref.read(apiProvider).cercaWikidata(query),
    );
