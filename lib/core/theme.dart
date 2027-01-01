import 'package:flutter/material.dart';

const wine = Color(0xFF6B0A1E);
const deepWine = Color(0xFF2A0208);
const crimson = Color(0xFFB30D36);
const gold = Color(0xFFF2B85B);
const lightGold = Color(0xFFFFE0A3);
const cream = Color(0xFFFDEFE0);

TextStyle serif(double size, {Color color = wine, double weight = 600}) =>
    TextStyle(
      fontFamily: 'Playfair',
      fontSize: size,
      color: color,
      fontVariations: [FontVariation('wght', weight)],
    );

TextStyle script(double size, {Color color = gold}) => TextStyle(
  fontFamily: 'Dancing',
  fontSize: size,
  color: color,
  fontVariations: const [FontVariation('wght', 600)],
);
