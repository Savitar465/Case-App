import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:market_app/core/theme/app_colors.dart';
import 'package:market_app/features/market/domain/entities/category.dart';
import 'package:market_app/features/market/presentation/bloc/market_cubit.dart';

import '../../../../core/theme/app_palette.dart';

/// Horizontal row of root categories (ending in "Ver más"), or subcategories
/// when a parent category is active.
class CategoryStrip extends StatelessWidget {
  const CategoryStrip({super.key});

  static const int _visibleCount = 5;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MarketCubit>().state;
    final cubit = context.read<MarketCubit>();

    if (state.selectedParentCategoryId != null) {
      final subcategories = state.currentSubcategories;
      if (subcategories.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 88,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        children: [
          for (final category in subcategories)
            _CategoryTile(
              label: category.nameEs,
              style: CategoryStyle.of(category),
              selected: category.id == state.selectedSubcategoryId,
              onTap: () => cubit.selectSubcategory(category.id),
            ),
        ],
      ),
    );
  }

  final categories = state.rootCategories
      .where((c) => c.name != 'Otros')
      .toList();
  final visible = categories.take(_visibleCount).toList();

  return SizedBox(
    height: 88,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      children: [
        for (final category in visible)
          _CategoryTile(
            label: category.nameEs,
            style: CategoryStyle.of(category),
            selected: false,
            onTap: () => cubit.selectParentCategory(category.id),
          ),
        if (categories.length > _visibleCount)
          _CategoryTile(
            label: 'Ver más',
            style: const CategoryStyle(Icons.grid_view_rounded, Colors.grey),
            selected: false,
            onTap: () => _showAll(context, categories),
          ),
      ],
    ),
  );
  }

  void _showAll(BuildContext context, List<MarketCategory> categories) {
    final cubit = context.read<MarketCubit>();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          child: Wrap(
            spacing: 4,
            runSpacing: 12,
            children: [
              for (final category in categories)
                _CategoryTile(
                  label: category.nameEs,
                  style: CategoryStyle.of(category),
                  selected: false,
                  onTap: () {
                    cubit.selectParentCategory(category.id);
                    Navigator.of(sheetContext).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class CategoryStyle {
  const CategoryStyle(this.icon, this.color);

  final IconData icon;
  final Color color;

  Color adaptiveColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? Color.lerp(color, Colors.white, 0.25)!
      : color;

  static const _fallbackPalette = <Color>[
    Color(0xFFFF7043),
    Color(0xFFE91E63),
    Color(0xFFFF9800),
    Color(0xFF00BFA5),
    Color(0xFF2979FF),
    Color(0xFFAB47BC),
    Color(0xFF43A047),
    Color(0xFFEF5350),
    Color(0xFF5C6BC0),
    Color(0xFF00ACC1),
  ];

  /// Maps the category's key or DB `icon` hex code point to a vibrant style.
  static CategoryStyle of(MarketCategory category) {
    final mapped = switch (category.name.toLowerCase()) {
      'food' || 'comida' => const CategoryStyle(
        Icons.lunch_dining,
        Color(0xFFFF8A00),
      ),
      'education' || 'educacion' => const CategoryStyle(
        Icons.school,
        Color(0xFF3949AB),
      ),
      'health' || 'salud' => const CategoryStyle(
        Icons.monitor_heart,
        Color(0xFFE53935),
      ),
      'entertainment' || 'entretenimiento' => const CategoryStyle(
        Icons.movie_filter,
        Color(0xFFD81B60),
      ),
      'sports' || 'deportes' || 'gimnasios' => const CategoryStyle(
        Icons.fitness_center,
        Color(0xFF00897B),
      ),
      'technology' || 'tecnologia' => const CategoryStyle(
        Icons.devices,
        Color(0xFF0288D1),
      ),
      'travel' || 'viajes' => const CategoryStyle(
        Icons.flight,
        Color(0xFF039BE5),
      ),
      'music' || 'musica' => const CategoryStyle(
        Icons.music_note,
        Color(0xFF8E24AA),
      ),
      'shopping' || 'compras' => const CategoryStyle(
        Icons.shopping_bag,
        Color(0xFFEF6C00),
      ),
      'finance' || 'finanzas' => const CategoryStyle(
        Icons.savings,
        Color(0xFF2E7D32),
      ),
      _ => null,
    };
    if (mapped != null) return mapped;

    final color = _colorFor(category);
    return CategoryStyle(_parseIcon(category.icon) ?? Icons.storefront, color);
  }

  static Color _colorFor(MarketCategory category) {
    final key = '${category.name} ${category.nameEs}'.toLowerCase();
    if (key.contains('cafe') || key.contains('coffee')) {
      return const Color(0xFFE65100);
    }
    if (key.contains('restauran') ||
        key.contains('comida') ||
        key.contains('food')) {
      return const Color(0xFFFF5252);
    }
    if (key.contains('panad') ||
        key.contains('pastel') ||
        key.contains('bakery')) {
      return const Color(0xFFFB8C00);
    }
    if (key.contains('helad') || key.contains('ice')) {
      return const Color(0xFFEC407A);
    }
    if (key.contains('cine') ||
        key.contains('movie') ||
        key.contains('karaoke')) {
      return const Color(0xFFD81B60);
    }
    if (key.contains('disco') || key.contains('bar') || key.contains('event')) {
      return const Color(0xFF7E57C2);
    }
    if (key.contains('gym') ||
        key.contains('gimnasio') ||
        key.contains('fit')) {
      return const Color(0xFF00897B);
    }
    if (key.contains('ferret') || key.contains('hardware')) {
      return const Color(0xFFF57C00);
    }
    if (key.contains('abogad') || key.contains('legal')) {
      return const Color(0xFF3949AB);
    }
    final index = category.id.hashCode.abs() % _fallbackPalette.length;
    return _fallbackPalette[index];
  }

  static IconData? _parseIcon(String? iconHex) {
    if (iconHex == null || iconHex.isEmpty) return null;
    final clean = iconHex.startsWith('0x') ? iconHex.substring(2) : iconHex;
    final codePoint = int.tryParse(clean, radix: 16);
    if (codePoint == null) return null;
    // Dynamic icon code point from DB categories.icon.
    // ignore: non_const_argument_for_const_parameter
    return IconData(codePoint, fontFamily: 'MaterialIcons');
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.label,
    required this.style,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final CategoryStyle style;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final iconColor = style.adaptiveColor(context);
    return SizedBox(
      width: 78,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: selected
                      ? iconColor.withValues(alpha: 0.14)
                      : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: Icon(style.icon, color: iconColor, size: 32),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.15,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? AppColors.purple
                      : context.palette.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
