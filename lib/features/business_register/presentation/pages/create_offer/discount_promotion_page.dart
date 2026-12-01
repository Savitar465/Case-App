import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../domain/entities/catalog_item.dart';
import '../../../domain/entities/promotion_draft.dart';
import '../../widgets/flash_offer_fields.dart';
import '../../widgets/promotion_widgets.dart';

/// "Configuración de Descuento": one percentage or fixed-Bs discount applied
/// to every selected item. Pops a [PromotionDraft] of type discount.
class DiscountPromotionPage extends StatefulWidget {
  const DiscountPromotionPage({super.key, required this.items, this.initial});

  final List<CatalogItem> items;

  /// Set when editing an existing offer.
  final PromotionDraft? initial;

  @override
  State<DiscountPromotionPage> createState() => _DiscountPromotionPageState();
}

class _DiscountPromotionPageState extends State<DiscountPromotionPage> {
  late final _editor = FlashOfferEditor(
    window: widget.initial?.window ?? defaultPromotionWindow(),
  );
  late final List<CatalogItem> _items = [
    ...?widget.initial?.lines.map((line) => line.item),
    if (widget.initial == null) ...widget.items,
  ];
  late DiscountMode _mode =
      widget.initial?.discountMode ?? DiscountMode.percentage;
  late final _value = TextEditingController(
    text: formatAmount(widget.initial?.discountValue ?? 25),
  );

  bool get _isEdit => widget.initial != null;

  double get _amount => double.tryParse(_value.text.replaceAll(',', '.')) ?? 0;

  @override
  void dispose() {
    _editor.dispose();
    _value.dispose();
    super.dispose();
  }

  PromotionDraft _draft(OfferWindow window) => PromotionDraft(
    type: PromotionType.discount,
    window: window,
    lines: [for (final item in _items) PromotionLine(item: item)],
    discountMode: _mode,
    discountValue: _amount,
  );

  void _submit() {
    final amount = _amount;
    if (amount <= 0) {
      showPromoError(context, 'Ingresa el descuento');
      return;
    }
    if (_mode == DiscountMode.percentage && amount >= 100) {
      showPromoError(context, 'El descuento debe ser menor al 100%');
      return;
    }
    if (_mode == DiscountMode.fixedAmount) {
      for (final item in _items) {
        if (amount >= item.price) {
          showPromoError(
            context,
            'El descuento debe ser menor al precio de "${item.name}" '
            '(Bs ${formatAmount(item.price)})',
          );
          return;
        }
      }
    }
    final window = _editor.buildWindow(
      onError: (message) => showPromoError(context, message),
      withRepeat: false,
    );
    if (window == null) return;
    Navigator.of(context).pop(_draft(window));
  }

  @override
  Widget build(BuildContext context) {
    // Only for the live price preview; the real window is built on submit.
    final preview = _draft(defaultPromotionWindow());
    final amountLabel = _mode == DiscountMode.percentage
        ? '${formatAmount(_amount)} %'
        : 'Bs ${formatAmount(_amount)}';
    return PromotionScaffold(
      title: 'Configuración de Descuento',
      buttonLabel: _isEdit ? 'Guardar cambios' : 'Crear descuento',
      onPressed: _submit,
      children: [
        const PromoSectionTitle('Productos seleccionados'),
        for (final item in _items) ...[
          _DiscountLineCard(
            item: item,
            finalPrice: preview.discountedPrice(item),
            amountLabel: amountLabel,
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 6),
        PromoCard(
          highlighted: true,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.sell_rounded, color: AppColors.purple),
                  const SizedBox(width: 8),
                  Text(
                    'Aplicar descuento',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: promoInkOf(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _ModeCard(
                      icon: Icons.percent_rounded,
                      label: 'Porcentaje (%)',
                      selected: _mode == DiscountMode.percentage,
                      onTap: () =>
                          setState(() => _mode = DiscountMode.percentage),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ModeCard(
                      icon: Icons.payments_rounded,
                      label: 'Bs Fijo',
                      selected: _mode == DiscountMode.fixedAmount,
                      onTap: () =>
                          setState(() => _mode = DiscountMode.fixedAmount),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Text(
                    'Descuento',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _value,
                      onChanged: (_) => setState(() {}),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: InputDecoration(
                        prefixText: _mode == DiscountMode.fixedAmount
                            ? 'Bs '
                            : null,
                        suffixText: _mode == DiscountMode.percentage
                            ? '%'
                            : null,
                        filled: true,
                        fillColor: context.palette.surface,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: context.palette.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.purple),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _mode == DiscountMode.percentage
                    ? 'Se aplicará un ${formatAmount(_amount)}% de descuento '
                          'en los productos seleccionados.'
                    : 'Se descontarán Bs ${formatAmount(_amount)} del precio '
                          'de cada producto seleccionado.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: context.palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
        PromoScheduleSection(title: 'Vigencia del descuento', editor: _editor),
        const SizedBox(height: 14),
        const PromoInfoNote(
          'El descuento estará disponible durante el período establecido.',
        ),
      ],
    );
  }
}

class _DiscountLineCard extends StatelessWidget {
  const _DiscountLineCard({
    required this.item,
    required this.finalPrice,
    required this.amountLabel,
  });

  final CatalogItem item;
  final double finalPrice;
  final String amountLabel;

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(fontSize: 12, color: context.palette.textSecondary);
    const strong = TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w900,
      color: AppColors.purple,
    );
    return PromoCard(
      child: Row(
        children: [
          ItemThumb(url: item.photoUrl, size: 60),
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
                  style: muted,
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: context.palette.purpleSurface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Precio con descuento: Bs ${formatAmount(finalPrice)}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.purple,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 1,
            height: 70,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            color: context.palette.border,
          ),
          Column(
            children: [
              Text('Descuento', style: muted),
              Text(amountLabel, style: strong),
              const SizedBox(height: 4),
              Text('Precio final', style: muted),
              Text('Bs ${formatAmount(finalPrice)}', style: strong),
            ],
          ),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.palette.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.purple : context.palette.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.purple,
                child: Icon(icon, color: Colors.white, size: 18),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: promoInkOf(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
