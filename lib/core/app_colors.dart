import 'package:flutter/material.dart';

class AppColors {
  static const cyan = Color(0xFF14ACD6);
  static const indigo = Color(0xFF374295);
  static const bg = Color(0xFFF8F9FD);
  static const fieldFill = Color(0xFFFFF8F6);
  static const textDark = Color(0xFF1B1B1F);
  static const textGrey = Color(0xFF9A9A9A);
  static const link = Color(0xFF1B8AC6);

  static const gradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [cyan, indigo],
  );
}
