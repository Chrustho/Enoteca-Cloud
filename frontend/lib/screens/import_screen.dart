import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../app/theme.dart';
import '../providers/catalog_provider.dart';
import '../providers/import_provider.dart';
import '../widgets/async_state_view.dart';

class SchermataImport extends ConsumerWidget {
  const SchermataImport({super.key});

  Future<void> _scegli(WidgetRef ref) async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'json'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final f = result.files.first;
    if (f.bytes == null) return;
    await eseguiImport(ref, bytes: f.bytes!, filename: f.name);
    ref.invalidate(catalogoProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(risultatoImportProvider);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('IMPORT', style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 4),
          Text('Import massivo',
              style: Theme.of(context).textTheme.displaySmall),
          const SizedBox(height: 8),
          Text('Carica un file CSV o JSON di schede vino.',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _scegli(ref),
            icon: const Icon(Icons.upload_file),
            label: const Text('Scegli file CSV/JSON'),
          ),
          const SizedBox(height: 24),
          if (result != null)
            Expanded(
              child: VistaStatoAsync(
                value: result,
                data: (res) => ListView(
                  children: [
                    Row(
                      children: [
                        _BoxStatistica(
                          child: _Statistica(
                              label: 'Inseriti',
                              value: res.inseriti,
                              color: AppColors.gold),
                        ),
                        const SizedBox(width: 12),
                        _BoxStatistica(
                          child: _Statistica(
                              label: 'Scartati',
                              value: res.scartati,
                              color: AppColors.muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (res.errori.isNotEmpty) ...[
                      Text('Righe scartate',
                          style: Theme.of(context).textTheme.headlineMedium),
                      const SizedBox(height: 8),
                      for (final e in res.errori)
                        Card(
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: const Icon(Icons.warning_amber,
                                color: AppColors.muted),
                            title: Text('Riga ${e.riga}'),
                            subtitle: Text(e.motivo),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BoxStatistica extends StatelessWidget {
  final Widget child;
  const _BoxStatistica({required this.child});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: child,
      );
}

class _Statistica extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _Statistica({required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$value',
              style: Theme.of(context)
                  .textTheme
                  .displaySmall
                  ?.copyWith(color: color)),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      );
}
