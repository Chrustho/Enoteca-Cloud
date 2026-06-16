import 'package:flutter/material.dart';

// hash fatto a mano: String.hashCode non è stabile tra avvii/piattaforme, e mi serve che lo stesso nome dia sempre lo stesso colore
int _hashStabile(String s) {
  var h = 0;
  for (final unit in s.codeUnits) {
    h = (h * 31 + unit) & 0x7fffffff;
  }
  return h;
}

// Gradiente dal nome del vino (così ogni card ha il suo, senza immagini). Cambio solo la tonalità; saturazione e luminosità basse e fisse per restare in tema
LinearGradient gradienteVino(String nome) {
  final h = _hashStabile(nome);
  final hue = (h % 360).toDouble();
  final hue2 = ((h % 360 + 26) % 360).toDouble(); // secondo stop poco spostato
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      HSLColor.fromAHSL(1, hue, 0.30, 0.19).toColor(),
      HSLColor.fromAHSL(1, hue2, 0.36, 0.31).toColor(),
    ],
  );
}
