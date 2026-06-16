import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../app/theme.dart';
import '../models/api_exception.dart';

// Disegna i 3 stati di una chiamata (caricamento, errore e dato pronto) sempre allo stesso modo
// Sfrutta Asyncvalue
class VistaStatoAsync<T> extends StatelessWidget {
  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback? onRetry;

  const VistaStatoAsync({
    super.key,
    required this.value,
    required this.data,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    // Dato in caricamento
    return value.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(48),
          child: CircularProgressIndicator(color: AppColors.gold),
        ),
      ),
      // Errore
      error: (e, _) {
        final message =
            e is ApiException ? e.message : 'Si è verificato un errore imprevisto.';
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: AppColors.gold, size: 40),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              if (onRetry != null) ...[
                const SizedBox(height: 16),
                FilledButton(onPressed: onRetry, child: const Text('Riprova')),
              ],
            ],
          ),
        );
      },
      // Dato ricevuto correttamente
      data: data,
    );
  }
}
