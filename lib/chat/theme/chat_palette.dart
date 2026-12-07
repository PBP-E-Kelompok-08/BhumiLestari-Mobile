import 'package:flutter/material.dart';

/// Palet warna resmi modul Chat BhumiLestari mengikuti desain Figma.
abstract final class ChatPalette {
  static const Color canvas = Color(0xFFE9F3CF);
  static const Color darkSage = Color(0xFF4D665D);
  static const Color appBarSage = Color(0xFF617970);
  static const Color appBarIconDark = Color(0xFF253931);
  static const Color oliveAccent = Color(0xFFADC178);
  static const Color oliveSwitchInactive = Color(0xFFC1CF9B);
  static const Color forestText = Color(0xFF1A2F35);
  static const Color creamText = Color(0xFFF2EAC0);
  static const Color bubbleSurface = Color(0xFFF8F9FE);
  static const Color bubbleBodyText = Color(0xFF55565B);
  static const Color chipUnselected = Color(0xFFEEEEEE);
  static const Color avatarBackground = Color(0xFFD9D9D9);
  static const Color avatarIcon = Color(0xFF8D8585);
  static const Color errorRed = Color(0xFFCB5242);
  static const Color deleteRed = Color(0xFFE53935);
  static const Color reportBuyerOrange = Color(0xFFD38D56);
  static const Color starActive = Color(0xFFFFE540);
  static const Color starInactive = Color(0xFFF0EAD2);
}

/// Alias agar referensi lama `BuyerChatPalette` tetap kompatibel.
typedef BuyerChatPalette = ChatPalette;
