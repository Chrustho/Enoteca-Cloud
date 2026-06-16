import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/import_result.dart';
import 'action_notifier.dart';
import 'api_provider.dart';

final risultatoImportProvider =
    NotifierProvider<
      ActionNotifier<RisultatoImport>,
      AsyncValue<RisultatoImport>?
    >(ActionNotifier.new);

Future<void> eseguiImport(
  WidgetRef ref, {
  required List<int> bytes,
  required String filename,
}) => executeAction(
  ref,
  risultatoImportProvider,
  () => ref.read(apiProvider).importWines(bytes: bytes, filename: filename),
);
