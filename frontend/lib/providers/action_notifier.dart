import 'package:flutter_riverpod/flutter_riverpod.dart';

// Notifier per azioni da bottone
class ActionNotifier<T> extends Notifier<AsyncValue<T>?> {
  @override
  AsyncValue<T>? build() => null;
  void set(AsyncValue<T>? value) => state = value;
}

Future<void> executeAction<T>(
  WidgetRef ref,
  NotifierProvider<ActionNotifier<T>, AsyncValue<T>?> provider,
  Future<T> Function() azione,
) async {
  ref.read(provider.notifier).set(const AsyncValue.loading());
  try {
    ref.read(provider.notifier).set(AsyncValue.data(await azione()));
  } catch (e, st) {
    ref.read(provider.notifier).set(AsyncValue.error(e, st));
  }
}

// Notifier generici per stato semplice condiviso tra schermate e provider
class StringNotifier extends Notifier<String> {
  @override
  String build() => '';
  void set(String v) => state = v;
}

class BoolNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void set(bool v) => state = v;
}
