import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/router.dart';
import 'app/theme.dart';

void main() => runApp(const ProviderScope(child: AppEnoteca()));

class AppEnoteca extends StatelessWidget {
  const AppEnoteca({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Enoteca Cloud',
      debugShowCheckedModeBanner: false,
      theme: costruisciTema(),
      routerConfig: routerApp,
    );
  }
}
