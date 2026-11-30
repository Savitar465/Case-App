import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';

/// Cabecera limpia para el flujo de planes y pagos adaptada a [AppColors] y [AppPalette].
class PlansHeader extends StatelessWidget {
  const PlansHeader({super.key, required this.title, this.onBack});

  final String title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topPadding = MediaQuery.of(context).padding.top;

    // Fondo suave morado en claro y superficie oscura en oscuro,
    // manteniendo coherencia con AppColors.purpleSurface y AppPalette.dark.
    final backgroundColor = isDark ? palette.surface : AppColors.purpleSurface;
    final accentColor = isDark ? AppColors.purple : palette.textPrimary;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: topPadding + 6,
        bottom: 12,
        left: 8,
        right: 16,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(bottom: BorderSide(color: palette.border, width: 1)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Volver',
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: accentColor,
              size: 20,
            ),
            onPressed: onBack ?? () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}
