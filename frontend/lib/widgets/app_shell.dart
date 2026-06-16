import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../app/theme.dart';

class ShellApp extends StatelessWidget {
  final Widget child;
  const ShellApp({super.key, required this.child});

  static const _destinations = [
    (route: '/catalogo', label: 'Catalogo', icon: Icons.grid_view_outlined),
    (route: '/ricerca', label: 'Ricerca', icon: Icons.search),
    (route: '/etichetta', label: 'Etichetta', icon: Icons.camera_alt_outlined),
    (route: '/import', label: 'Import', icon: Icons.upload_file_outlined),
  ];

  bool _isActive(String location, String route) => location.startsWith(route);

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    return Scaffold(
      body: Column(
        children: [
          Container(
            height: 64,
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 26),
            child: Row(
              children: [
                Text('Enoteca',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 24)),
                const SizedBox(width: 32),
                for (final d in _destinations)
                  _VoceNav(
                    label: d.label,
                    icon: d.icon,
                    active: _isActive(location, d.route),
                    onTap: () => context.go(d.route),
                  ),
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _VoceNav extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;
  const _VoceNav({required this.label, required this.icon, required this.active, required this.onTap});

  // raggio del pill: lo stesso su Material e InkWell, così il ripple resta clippato
  static const _raggioPill = BorderRadius.all(Radius.circular(10));

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.gold : AppColors.muted;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Material(
        color: active ? AppColors.surfaceContainer : Colors.transparent,
        borderRadius: _raggioPill,
        child: InkWell(
          borderRadius: _raggioPill,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 17, color: color),
                const SizedBox(width: 7),
                Text(label, style: TextStyle(
                  color: color, fontSize: 13,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
