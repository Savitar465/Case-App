import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../favorites/domain/entities/favorite_kind.dart';
import '../../../favorites/presentation/widgets/favorite_button.dart';
import '../../domain/entities/item.dart';
import '../../domain/entities/item_type.dart';
import '../../domain/repositories/item_repository.dart';
import '../bloc/item_list_cubit.dart';

/// Items list (Productos / Servicios) embedded inside a parent scroll view.
///
/// Owns its own [ItemListCubit] scoped to [businessId] unless one is supplied.
/// Uses shrink-wrap so it can sit inside a `SingleChildScrollView` (e.g.
/// BusinessProfilePage).
class BusinessItemsSection extends StatelessWidget {
  const BusinessItemsSection({
    super.key,
    required this.businessId,
    this.cubit,
    this.onSeeAll,
    this.asCards = true,
    this.selectedItemId,
    this.selectedItemIds = const {},
    this.onItemTap,
  });

  final String businessId;

  /// Optional externally-owned cubit. When provided, the parent controls its
  /// lifecycle and can trigger [ItemListCubit.refresh] (e.g. pull-to-refresh).
  /// When null, this widget creates and owns its own cubit.
  final ItemListCubit? cubit;

  /// When provided, a "Ver todas" link is shown next to the filter pills.
  final VoidCallback? onSeeAll;

  /// When true, items are rendered as a horizontal scroll of cards.
  /// When false, items are rendered as a vertical list of rows.
  final bool asCards;

  /// ID of a single selected item (convenience parameter).
  final String? selectedItemId;

  /// Set of selected item IDs (for multi-selection, list layout only).
  final Set<String> selectedItemIds;

  /// Called when an item card or row is tapped.
  final ValueChanged<Item>? onItemTap;

  Set<String> get _effectiveSelectedIds => selectedItemId != null
      ? {...selectedItemIds, selectedItemId!}
      : selectedItemIds;

  @override
  Widget build(BuildContext context) {
    final effectiveIds = _effectiveSelectedIds;
    final externalCubit = cubit;
    if (externalCubit != null) {
      return BlocProvider<ItemListCubit>.value(
        value: externalCubit,
        child: _SectionBody(
          onSeeAll: onSeeAll,
          asCards: asCards,
          selectedItemIds: effectiveIds,
          onItemTap: onItemTap,
        ),
      );
    }
    return BlocProvider<ItemListCubit>(
      create: (context) => ItemListCubit(
        repository: context.read<ItemRepository>(),
        businessId: businessId,
      )..initialize(),
      child: _SectionBody(
        onSeeAll: onSeeAll,
        asCards: asCards,
        selectedItemIds: effectiveIds,
        onItemTap: onItemTap,
      ),
    );
  }
}

class _SectionBody extends StatelessWidget {
  const _SectionBody({
    this.onSeeAll,
    this.asCards = true,
    this.selectedItemIds = const {},
    this.onItemTap,
  });

  final VoidCallback? onSeeAll;
  final bool asCards;
  final Set<String> selectedItemIds;
  final ValueChanged<Item>? onItemTap;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ItemListCubit, ItemListState>(
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: ItemTypeTabs(
                    filter: state.filter,
                    onChanged: context.read<ItemListCubit>().selectFilter,
                  ),
                ),
                if (onSeeAll != null) _SeeAllLink(onTap: onSeeAll!),
              ],
            ),
            const SizedBox(height: 12),
            _SectionContent(
              state: state,
              asCards: asCards,
              selectedItemIds: selectedItemIds,
              onItemTap: onItemTap,
            ),
          ],
        );
      },
    );
  }
}

class _SeeAllLink extends StatelessWidget {
  const _SeeAllLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Ver todas',
              style: TextStyle(
                color: AppColors.purple,
                fontWeight: FontWeight.w600,
              ),
            ),
            Icon(Icons.chevron_right, color: AppColors.purple, size: 20),
          ],
        ),
      ),
    );
  }
}

class _SectionContent extends StatelessWidget {
  const _SectionContent({
    required this.state,
    this.asCards = true,
    this.selectedItemIds = const {},
    this.onItemTap,
  });

  final ItemListState state;
  final bool asCards;
  final Set<String> selectedItemIds;
  final ValueChanged<Item>? onItemTap;

  @override
  Widget build(BuildContext context) {
    if (state.isLoading && state.items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (state.error != null && state.items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(child: Text(state.error!)),
      );
    }
    final visible = state.visibleItems;
    if (visible.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: Text('No hay elementos para mostrar')),
      );
    }
    if (asCards) {
      return ItemsCardsCarousel(items: visible, onItemTap: onItemTap);
    }
    return ItemsList(
      items: visible,
      selectedItemIds: selectedItemIds,
      onItemTap: onItemTap,
    );
  }
}

class ItemTypeTabs extends StatelessWidget {
  const ItemTypeTabs({
    super.key,
    required this.filter,
    required this.onChanged,
  });

  final ItemTypeFilter filter;
  final ValueChanged<ItemTypeFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    // [filter] may be [ItemTypeFilter.all]; in that case no pill reads as
    // selected, which is fine for the two-pill toggle.
    return Wrap(
      spacing: 8,
      children: [
        _Pill(
          label: 'Servicios',
          value: ItemTypeFilter.services,
          filter: filter,
          onChanged: onChanged,
        ),
        _Pill(
          label: 'Productos',
          value: ItemTypeFilter.products,
          filter: filter,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.value,
    required this.filter,
    required this.onChanged,
  });

  final String label;
  final ItemTypeFilter value;
  final ItemTypeFilter filter;
  final ValueChanged<ItemTypeFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = filter == value;
    return GestureDetector(
      onTap: () => onChanged(value),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.purple : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : context.palette.textPrimary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class ItemsCardsCarousel extends StatelessWidget {
  const ItemsCardsCarousel({super.key, required this.items, this.onItemTap});

  final List<Item> items;
  final ValueChanged<Item>? onItemTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 206,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final item = items[index];
          return ItemCard(
            item: item,
            onTap: onItemTap != null ? () => onItemTap!(item) : null,
          );
        },
      ),
    );
  }
}

/// Rounded photo with the name and price below it, without a card around.
class ItemCard extends StatelessWidget {
  const ItemCard({super.key, required this.item, this.width = 160, this.onTap});

  final Item item;
  final double width;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: _ItemCover(item: item),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: _ItemFavoriteButton(item: item),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 2),
            Text(
              formatItemPrice(item.currency, item.price),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ItemsList extends StatelessWidget {
  const ItemsList({
    super.key,
    required this.items,
    this.shrinkWrap = true,
    this.selectedItemIds = const {},
    this.onItemTap,
  });

  final List<Item> items;
  final bool shrinkWrap;
  final Set<String> selectedItemIds;
  final ValueChanged<Item>? onItemTap;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap
          ? const NeverScrollableScrollPhysics()
          : const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = items[index];
        return ItemRow(
          item: item,
          isSelected: selectedItemIds.contains(item.id),
          onTap: onItemTap != null ? () => onItemTap!(item) : null,
        );
      },
    );
  }
}

class ItemRow extends StatelessWidget {
  const ItemRow({
    super.key,
    required this.item,
    this.isSelected = false,
    this.onTap,
  });

  final Item item;
  final bool isSelected;

  /// Toggles the selection; without it no selection circle is shown.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final description = item.description;
    return Semantics(
      selected: onTap == null ? null : isSelected,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: isSelected ? context.palette.purpleSurface : null,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? AppColors.purple : context.palette.border,
              width: 1.5,
            ),
          ),
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox.square(
                  dimension: 96,
                  child: _ItemCover(item: item),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (description != null && description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: context.palette.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      formatItemPrice(item.currency, item.price),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.purple,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onTap != null) ...[
                    Icon(
                      isSelected ? Icons.check_circle : Icons.circle_outlined,
                      color: isSelected
                          ? AppColors.purple
                          : context.palette.textMuted,
                      size: 26,
                    ),
                    const SizedBox(height: 10),
                  ],
                  _ItemFavoriteButton(item: item, onSurface: false),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemFavoriteButton extends StatelessWidget {
  const _ItemFavoriteButton({required this.item, this.onSurface = true});

  final Item item;
  final bool onSurface;

  @override
  Widget build(BuildContext context) {
    return FavoriteButton(
      kind: item.type == ItemType.service
          ? FavoriteKind.service
          : FavoriteKind.product,
      targetId: item.id,
      onSurface: onSurface,
    );
  }
}

/// First photo of the item, or a placeholder.
class _ItemCover extends StatelessWidget {
  const _ItemCover({required this.item});

  final Item item;

  @override
  Widget build(BuildContext context) {
    if (item.images.isEmpty) return const _CoverPlaceholder();
    return Image.network(
      item.images.first.url,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const _CoverPlaceholder(),
    );
  }
}

String formatItemPrice(String currency, double price) {
  final isWhole = price.truncateToDouble() == price;
  final amount = price.toStringAsFixed(isWhole ? 0 : 2);
  final symbol = switch (currency) {
    'USD' => r'$',
    'BOB' => 'Bs. ',
    _ => '$currency ',
  };
  return '$symbol$amount';
}

class _CoverPlaceholder extends StatelessWidget {
  const _CoverPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.palette.mutedFill,
      alignment: Alignment.center,
      child: Icon(
        Icons.image_outlined,
        size: 24,
        color: context.palette.textMuted,
      ),
    );
  }
}
