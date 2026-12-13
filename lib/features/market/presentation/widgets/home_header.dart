import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:market_app/core/theme/app_colors.dart';
import 'package:market_app/features/market/presentation/bloc/market_cubit.dart';
import 'package:market_app/features/market/presentation/widgets/category_strip.dart';
import 'package:market_app/features/notifications/presentation/bloc/notifications_cubit.dart';
import 'package:market_app/features/notifications/presentation/pages/notifications_page.dart';

export 'home_search_field.dart';

/// "📍 Pando ⌄" location label (or "< Categoría" when inside a parent category)
/// plus the notifications bell.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.onLocationTap});

  final VoidCallback onLocationTap;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MarketCubit>().state;
    final parentCategory = state.selectedParentCategory;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 4),
      child: Row(
        children: [
          if (parentCategory != null) ...[
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => context.read<MarketCubit>().exitParentCategory(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: AppColors.purple,
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          parentCategory.nameEs,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Builder(
                        builder: (context) {
                          final style = CategoryStyle.of(parentCategory);
                          return Icon(
                            style.icon,
                            color: style.adaptiveColor(context),
                            size: 24,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ] else ...[
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onLocationTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.location_on,
                      color: AppColors.purple,
                      size: 22,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      state.locationLabel,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down, size: 22),
                  ],
                ),
              ),
            ),
            const Spacer(),
          ],
          BlocSelector<NotificationsCubit, NotificationsState, int>(
            selector: (state) => state.unreadCount,
            builder: (context, unreadCount) => IconButton(
              tooltip: 'Notificaciones',
              onPressed: () =>
                  Navigator.of(context).pushNamed(NotificationsPage.routeName),
              icon: Badge(
                isLabelVisible: unreadCount > 0,
                backgroundColor: AppColors.purple,
                label: Text(
                  unreadCount > 99 ? '99+' : '$unreadCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Icon(Icons.notifications_none_rounded, size: 28),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Section heading with an optional leading icon and trailing badge.
class HomeSectionTitle extends StatelessWidget {
  const HomeSectionTitle({
    super.key,
    required this.title,
    this.icon,
    this.iconColor,
    this.trailing,
  });

  final String title;
  final IconData? icon;
  final Color? iconColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}
