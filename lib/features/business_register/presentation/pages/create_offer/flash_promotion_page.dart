import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../domain/entities/catalog_item.dart';
import '../../../domain/entities/promotion_draft.dart';
import '../../widgets/flash_offer_fields.dart';
import '../../widgets/promotion_widgets.dart';

/// "Configuración de Oferta Flash": a special price per item, validity and
/// optional repeat days. Pops a [PromotionDraft] of type flash.
class FlashPromotionPage extends StatefulWidget {
  const FlashPromotionPage({super.key, required this.items, this.initial});

  final List<CatalogItem> items;

  /// Set when editing an existing offer.
  final PromotionDraft? initial;

  @override
  State<FlashPromotionPage> createState() => _FlashPromotionPageState();
}

class _FlashPromotionPageState extends State<FlashPromotionPage> {
  late final _editor = FlashOfferEditor(window: widget.initial?.window);
  late final List<PromotionLine> _lines =
      widget.initial?.lines.toList() ??
      [
        for (final item in widget.items)
          PromotionLine(item: item, offerPrice: _suggestedPrice(item)),
      ];

  bool get _isEdit => widget.initial != null;

  /// 25 % off, rounded to whole Bs.
  static double _suggestedPrice(CatalogItem item) {
    final price = (item.price * 0.75).roundToDouble();
    return price >= item.price ? (item.price - 1).clamp(0, item.price) : price;
  }

  @override
  void dispose() {
    _editor.dispose();
    super.dispose();
  }

  void _setPrice(int index, double price) => setState(() {
    final line = _lines[index];
    _lines[index] = PromotionLine(item: line.item, offerPrice: price);
  });

  Future<void> _typePrice(int index) async {
    final line = _lines[index];
    final value = await askAmount(
      context,
      title: 'Precio de oferta',
      initial: line.offerPrice ?? line.item.price,
    );
    if (value != null && mounted) _setPrice(index, value);
  }

  void _remove(int index) {
    if (_lines.length == 1) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _lines.removeAt(index));
  }

  void _submit() {
    for (final line in _lines) {
      final price = line.offerPrice ?? 0;
      if (price <= 0 || price >= line.item.price) {
        showPromoError(
          context,
          'El precio de oferta de "${line.item.name}" debe ser mayor a 0 y '
          'menor al precio normal',
        );
        return;
      }
    }
    final window = _editor.buildWindow(
      onError: (message) => showPromoError(context, message),
    );
    if (window == null) return;
    Navigator.of(context).pop(
      PromotionDraft(
        type: PromotionType.flash,
        window: window,
        lines: List.unmodifiable(_lines),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PromotionScaffold(
      title: 'Configuración de Oferta Flash',
      buttonLabel: _isEdit ? 'Guardar cambios' : 'Crear oferta',
      onPressed: _submit,
      children: [
        const PromoSectionTitle('Productos seleccionados'),
        for (var i = 0; i < _lines.length; i++) ...[
          _FlashLineCard(
            line: _lines[i],
            onChanged: (price) => _setPrice(i, price),
            onTapPrice: () => _typePrice(i),
            onRemove: _isEdit ? null : () => _remove(i),
          ),
          const SizedBox(height: 10),
        ],
        PromoScheduleSection(
          title: 'Vigencia de la oferta',
          editor: _editor,
          showRepeat: true,
        ),
      ],
    );
  }
}

class _FlashLineCard extends StatelessWidget {
  const _FlashLineCard({
    required this.line,
    required this.onChanged,
    required this.onTapPrice,
    required this.onRemove,
  });

  final PromotionLine line;
  final ValueChanged<double> onChanged;
  final VoidCallback onTapPrice;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final item = line.item;
    final price = line.offerPrice ?? item.price;
    final percent = item.price > 0
        ? ((1 - price / item.price) * 100).round()
        : 0;
    return PromoCard(
      child: Row(
        children: [
          ItemThumb(url: item.photoUrl, size: 52),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  'Precio normal: Bs ${formatAmount(item.price)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: context.palette.textSecondary,
                  ),
                ),
                if (percent > 0) ...[
                  const SizedBox(height: 6),
                  _Chip('$percent% desc.'),
                ],
              ],
            ),
          ),
          Container(
            width: 1,
            height: 70,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: context.palette.border,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Precio de oferta',
                style: TextStyle(
                  fontSize: 12,
                  color: context.palette.textSecondary,
                ),
              ),
              InkWell(
                onTap: onTapPrice,
                child: Text(
                  'Bs ${formatAmount(price)}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: AppColors.purple,
                  ),
                ),
              ),
              RoundStepper(value: price, min: 1, onChanged: onChanged),
            ],
          ),
          if (onRemove != null)
            IconButton(
              tooltip: 'Quitar',
              visualDensity: VisualDensity.compact,
              onPressed: onRemove,
              icon: const Icon(Icons.delete_outline_rounded),
              color: AppColors.purple,
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: context.palette.purpleSurface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: AppColors.purple,
        ),
      ),
    );
  }
}
