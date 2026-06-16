import 'package:flutter/material.dart';
import '../app/formatters.dart';
import '../app/theme.dart';
import '../app/wine_gradient.dart';
import '../models/wine.dart';

class SchedaVino extends StatelessWidget {
  final Vino vino;
  final VoidCallback onTap;
  const SchedaVino({super.key, required this.vino, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final produttoreAnnata = [
      if (vino.produttore != null) vino.produttore!,
      if (vino.annata != null) '${vino.annata}',
    ].join(' · ');

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 140,
              width: double.infinity,
              decoration: BoxDecoration(gradient: gradienteVino(vino.nome)),
              padding: const EdgeInsets.all(12),
              child: Align(
                alignment: Alignment.topLeft,
                child: vino.annata != null
                    ? Text(
                        '${vino.annata}',
                        style: TextStyle(
                          color: AppColors.cream.withValues(alpha: 0.8),
                          fontSize: 12,
                          letterSpacing: 1.0,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 14, 15, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (vino.denominazione != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Text(
                        vino.denominazione!.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),
                  Text(
                    vino.nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (produttoreAnnata.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        produttoreAnnata,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: AppColors.border),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(
                        vino.disponibilita != null
                            ? 'Disp. ${vino.disponibilita}'
                            : '',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const Spacer(),
                      Text(
                        vino.prezzo != null ? euro.format(vino.prezzo) : '—',
                        style: Theme.of(
                          context,
                        ).textTheme.titleLarge?.copyWith(color: AppColors.gold),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
