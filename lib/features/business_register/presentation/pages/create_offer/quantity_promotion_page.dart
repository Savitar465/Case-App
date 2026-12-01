import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../domain/entities/catalog_item.dart';
import '../../../domain/entities/promotion_draft.dart';
import '../../widgets/flash_offer_fields.dart';
import '../../widgets/promotion_widgets.dart';
import 'select_offer_items_page.dart';

/// "Promoción por cantidad": lleva N y paga M, applied to each selected
/// item separately. Pops a [PromotionDraft] of type quantity.
class QuantityPromotionPage extends StatefulWidget {
  const QuantityPromotionPage({
    super.key,
    required this.items,
    this.allItems = const [],
    this.initial,
  });

  final List<CatalogItem> items;

  /// Choices for "Editar"; empty hides the button.
  final List<CatalogItem> allItems;

  /// Set when editing an existing offer.
  final PromotionDraft? initial;

  @override
  State<QuantityPromotionPage> createState() => _QuantityPromotionPageState();
}

class _QuantityPromotionPageState extends State<QuantityPromotionPage> {
  static const _maxBuy = 10;

  late final _editor = FlashOfferEditor(
    window: widget.initial?.window ?? defaultPromotionWindow(),
  );
  late List<CatalogItem> _items =
      widget.initial?.lines.map((line) => line.item).toList() ??
      [...widget.items];
  late int _buy = widget.initial?.buyQuantity ?? 3;
  late int _pay = widget.initial?.payQuantity ?? 1;

  bool get _isEdit => widget.initial != null;

  @override
  void dispose() {
    _editor.dispose();
    super.dispose();
  }

  Future<void> _editSelection() async {
    final picked = await Navigator.of(context).push<List<CatalogItem>>(
      MaterialPageRoute(
        builder: (_) => SelectOfferItemsPage(
          items: widget.allItems,
          initialSelection: _items,
          pickOnly: true,
        ),
      ),
    );
    if (picked != null && mounted) setState(() => _items = picked);
  }

  void _remove(CatalogItem item) {
    if (_items.length == 1) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _items = [..._items]..remove(item));
  }

  void _setBuy(int value) => setState(() {
    _buy = value;
    if (_pay >= _buy) _pay = _buy - 1;
  });

  void _submit() {
    final window = _editor.buildWindow(
      onError: (message) => showPromoError(context, message),
      withRepeat: false,
    );
    if (window == null) return;
    Navigator.of(context).pop(
      PromotionDraft(
        type: PromotionType.quantity,
        window: window,
        lines: [for (final item in _items) PromotionLine(item: item)],
        buyQuantity: _buy,
        payQuantity: _pay,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final example = _items
        .take(2)
        .map((item) => '$_buy ${item.name}')
        .join(', o ');
    return PromotionScaffold(
      title: 'Configuración de Promoción',
      buttonLabel: _isEdit ? 'Guardar cambios' : 'Crear promoción',
      onPressed: _submit,
      children: [
        Row(
          children: [
            const Icon(Icons.sell_rounded, color: AppColors.purple, size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Promoción por cantidad',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: promoInkOf(context),
                    ),
                  ),
                  Text(
                    'Lleva más y paga menos',
                    style: TextStyle(color: context.palette.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
        PromoSectionTitle(
          'Productos seleccionados (${_items.length})',
          trailing: _isEdit || widget.allItems.isEmpty
              ? null
              : TextButton.icon(
                  onPressed: _editSelection,
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  label: const Text('Editar'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.purple,
                  ),
                ),
        ),
        PromoCard(
          highlighted: true,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Column(
            children: [
              for (final item in _items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      ItemThumb(url: item.photoUrl, size: 48),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Bs ${formatAmount(item.price)}',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: context.palette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!_isEdit)
                        IconButton(
                          tooltip: 'Quitar',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _remove(item),
                          icon: const Icon(Icons.close_rounded, size: 20),
                          color: AppColors.purple,
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const PromoSectionTitle(
          'Configura tu promoción',
          icon: Icons.settings_rounded,
        ),
        Row(
          children: [
            Expanded(
              child: _QuantityPicker(
                icon: Icons.shopping_bag_outlined,
                label: 'El cliente lleva',
                value: _buy,
                options: [for (var n = 2; n <= _maxBuy; n++) n],
                onChanged: _setBuy,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuantityPicker(
                icon: Icons.credit_card_rounded,
                label: 'El cliente paga',
                value: _pay,
                options: [for (var n = 1; n < _buy; n++) n],
                onChanged: (value) => setState(() => _pay = value),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _PromoBanner(buy: _buy, pay: _pay),
        const SizedBox(height: 14),
        PromoInfoNote(
          'Ejemplo: $example por el precio de $_pay.',
          title: 'Cada producto tiene su propia promoción.',
        ),
        PromoScheduleSection(
          title: 'Vigencia de la promoción',
          editor: _editor,
        ),
      ],
    );
  }
}

class _QuantityPicker extends StatelessWidget {
  const _QuantityPicker({
    required this.icon,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final int value;
  final List<int> options;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return PromoCard(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.purple, size: 20),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<int>(
            initialValue: value,
            key: ValueKey('$label-$value-${options.length}'),
            alignment: Alignment.center,
            isExpanded: true,
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
            items: [
              for (final n in options)
                DropdownMenuItem(
                  value: n,
                  alignment: Alignment.center,
                  child: Text(
                    '$n',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
            onChanged: (n) {
              if (n != null) onChanged(n);
            },
          ),
          const SizedBox(height: 4),
          Text(
            'cantidad',
            style: TextStyle(
              fontSize: 12,
              color: context.palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Big "3x1 · Lleva 3 y paga 1" preview.
class _PromoBanner extends StatelessWidget {
  const _PromoBanner({required this.buy, required this.pay});

  final int buy;
  final int pay;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: context.palette.purpleSurface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            '${buy}x$pay',
            style: TextStyle(
              fontSize: 56,
              height: 1,
              fontWeight: FontWeight.w900,
              color: promoInkOf(context),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.purple.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Lleva $buy y paga $pay',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: promoInkOf(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
