import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Tema utama aplikasi TRIM.
class AppTheme {
  AppTheme._();

  static ThemeData get light => ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.seed),
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.krem,
      );
}
