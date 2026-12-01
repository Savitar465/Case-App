import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../domain/entities/catalog_item.dart';
import '../../../domain/entities/promotion_draft.dart';
import '../../widgets/flash_offer_fields.dart';
import '../../widgets/promotion_widgets.dart';
import 'promotion_type_page.dart';

/// Step 1 of "Crear oferta": pick one or more products/services.
///
/// In the full flow it continues to [PromotionTypePage] and pops the
/// resulting [PromotionDraft]. With [pickOnly] it just pops the selected
/// `List<CatalogItem>` (used by "Editar" / "Agregar otro producto").
class SelectOfferItemsPage extends StatefulWidget {
  const SelectOfferItemsPage({
    super.key,
    required this.items,
    this.initialSelection = const [],
    this.pickOnly = false,
  });

  final List<CatalogItem> items;
  final List<CatalogItem> initialSelection;
  final bool pickOnly;

  @override
  State<SelectOfferItemsPage> createState() => _SelectOfferItemsPageState();
}

class _SelectOfferItemsPageState extends State<SelectOfferItemsPage> {
  final _search = TextEditingController();
  late final Set<String> _selectedIds = {
    for (final item in widget.initialSelection) item.id,
  };

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Selected items, in catalog order.
  List<CatalogItem> get _selected =>
      widget.items.where((item) => _selectedIds.contains(item.id)).toList();

  void _toggle(CatalogItem item) => setState(() {
    if (!_selectedIds.remove(item.id)) _selectedIds.add(item.id);
  });

  Future<void> _continue() async {
    final selected = _selected;
    if (selected.isEmpty) {
      showPromoError(context, 'Selecciona al menos un producto o servicio');
      return;
    }
    if (widget.pickOnly) {
      Navigator.of(context).pop(selected);
      return;
    }
    final draft = await Navigator.of(context).push<PromotionDraft>(
      MaterialPageRoute(
        builder: (_) =>
            PromotionTypePage(selected: selected, allItems: widget.items),
      ),
    );
    if (draft != null && mounted) Navigator.of(context).pop(draft);
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final visible = query.isEmpty
        ? widget.items
        : widget.items
              .where((item) => item.name.toLowerCase().contains(query))
              .toList();
    final count = _selectedIds.length;
    return PromotionScaffold(
      title: 'Crear oferta',
      buttonLabel: widget.pickOnly ? 'Listo' : 'Continuar',
      onPressed: _continue,
      footer: count == 0
          ? null
          : PromoInfoNote(
              count == 1
                  ? '1 producto seleccionado'
                  : '$count productos seleccionados',
            ),
      children: [
        Text(
          'Selecciona los productos o servicios',
          style: TextStyle(
            fontSize: 24,
            height: 1.15,
            fontWeight: FontWeight.w800,
            color: promoInkOf(context),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Puedes elegir uno o varios productos para tu oferta.',
          style: TextStyle(fontSize: 15, color: context.palette.textSecondary),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Buscar producto...',
            prefixIcon: const Icon(Icons.search_rounded),
            filled: true,
            fillColor: context.palette.surface,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide(color: context.palette.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: const BorderSide(color: AppColors.purple),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Text(
              'No hay productos que coincidan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: context.palette.textSecondary),
            ),
          ),
        for (final item in visible) ...[
          _SelectableItem(
            item: item,
            selected: _selectedIds.contains(item.id),
            onTap: () => _toggle(item),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _SelectableItem extends StatelessWidget {
  const _SelectableItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final CatalogItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: PromoCard(
        highlighted: selected,
        child: Row(
          children: [
            ItemThumb(url: item.photoUrl, size: 64),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Bs ${formatAmount(item.price)}',
                    style: TextStyle(color: context.palette.textSecondary),
                  ),
                ],
              ),
            ),
            Checkbox(
              value: selected,
              onChanged: (_) => onTap(),
              activeColor: AppColors.purple,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
