import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../app/theme.dart';
import '../models/wine.dart';
import '../providers/catalog_provider.dart';

// Riga di filter chip a tendina, popolate coi valori reali del catalogo (facet).
// Selezione -> aggiorna FiltriCatalogo -> catalogoProvider riquery (GET /wines, == esatto).
class FilterChipsCatalogo extends ConsumerWidget {
  const FilterChipsCatalogo({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final completo = ref.watch(catalogoCompletoProvider);
    final f = ref.watch(filtriCatalogoProvider);
    final vini = completo.asData?.value.elementi ?? const <Vino>[];

    // ref.read è usato nelle azioni lanciate da bottoni e non implementa il ridisegno continuo
    void applica(FiltriCatalogo nuovo) =>
        ref.read(filtriCatalogoProvider.notifier).update(nuovo);

    return Wrap(
      spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _ChipTendina(label: 'Regione', valore: f.regione,
            opzioni: facetValori(vini, (v) => v.regione),
            onScelto: (x) => applica(f.copyWith(regione: x))),
        _ChipTendina(label: 'Cantina', valore: f.cantina,
            opzioni: facetValori(vini, (v) => v.cantina),
            onScelto: (x) => applica(f.copyWith(cantina: x))),
        _ChipTendina(label: 'Vitigno', valore: f.vitigno,
            opzioni: facetValori(vini, (v) => v.vitigno),
            onScelto: (x) => applica(f.copyWith(vitigno: x))),
        _ChipTendina(label: 'Denominazione', valore: f.denominazione,
            opzioni: facetValori(vini, (v) => v.denominazione),
            onScelto: (x) => applica(f.copyWith(denominazione: x))),
        _ChipTendina(label: 'Annata', valore: f.annata?.toString(),
            opzioni: facetValori(vini, (v) => v.annata?.toString()),
            onScelto: (x) => applica(f.copyWith(annata: x == null ? null : int.tryParse(x)))),
        if (!f.isEmpty)
          TextButton(
            onPressed: () => ref.read(filtriCatalogoProvider.notifier).reset(),
            child: const Text('Azzera'),
          ),
      ],
    );
  }
}

// Una chip che apre un menu con i valori; se gia' selezionata mostra "label: valore" e la ✕.
class _ChipTendina extends StatelessWidget {
  final String label;
  final String? valore;
  final List<String> opzioni;
  final ValueChanged<String?> onScelto;
  const _ChipTendina({required this.label, required this.valore, required this.opzioni, required this.onScelto});

  @override
  Widget build(BuildContext context) {
    final attiva = valore != null;
    return MenuAnchor(
      builder: (context, controller, _) => InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: () => controller.isOpen ? controller.close() : controller.open(),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: attiva ? AppColors.surfaceContainer : AppColors.surface,
            border: Border.all(color: attiva ? AppColors.gold : AppColors.border),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(attiva ? '$label: $valore' : label,
                style: TextStyle(fontSize: 12, color: attiva ? AppColors.gold : AppColors.cream)),
            const SizedBox(width: 6),
            attiva
                ? InkWell(onTap: () => onScelto(null),
                    child: const Icon(Icons.close, size: 14, color: AppColors.muted))
                : const Icon(Icons.arrow_drop_down, size: 18, color: AppColors.muted),
          ]),
        ),
      ),
      menuChildren: [
        for (final o in opzioni)
          MenuItemButton(onPressed: () => onScelto(o), child: Text(o)),
        if (opzioni.isEmpty)
          const MenuItemButton(onPressed: null, child: Text('—')),
      ],
    );
  }
}
