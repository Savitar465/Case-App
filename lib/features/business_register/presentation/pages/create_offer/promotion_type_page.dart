import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../domain/entities/catalog_item.dart';
import '../../../domain/entities/promotion_draft.dart';
import '../../widgets/promotion_widgets.dart';
import 'combo_promotion_page.dart';
import 'discount_promotion_page.dart';
import 'flash_promotion_page.dart';
import 'quantity_promotion_page.dart';

/// Step 2 of "Crear oferta": choose the kind of promotion, then configure it
/// on the matching page. Pops the configured [PromotionDraft].
class PromotionTypePage extends StatefulWidget {
  const PromotionTypePage({
    super.key,
    required this.selected,
    required this.allItems,
  });

  final List<CatalogItem> selected;

  /// Every active item, for "Editar" / "Agregar otro producto".
  final List<CatalogItem> allItems;

  @override
  State<PromotionTypePage> createState() => _PromotionTypePageState();
}

class _PromotionTypePageState extends State<PromotionTypePage> {
  PromotionType _type = PromotionType.flash;

  static const _options = [
    _TypeOption(
      PromotionType.flash,
      Icons.timer_outlined,
      'Oferta Flash',
      'Tiempo limitado',
      'Una promoción por tiempo limitado, con repetición opcional.',
      Icons.bolt_rounded,
    ),
    _TypeOption(
      PromotionType.discount,
      Icons.sell_rounded,
      'Descuento',
      'Ej. 30% de descuento',
      'Un porcentaje o monto fijo menos sobre el precio normal.',
      Icons.percent_rounded,
    ),
    _TypeOption(
      PromotionType.quantity,
      Icons.inventory_2_rounded,
      'Promoción por cantidad',
      'Ej. Lleva 3 y paga 1',
      'El cliente lleva más unidades y paga menos.',
      Icons.layers_rounded,
    ),
    _TypeOption(
      PromotionType.combo,
      Icons.card_giftcard_rounded,
      'Combo',
      'Varios productos a un precio',
      'Agrupa varios productos y véndelos juntos a un precio especial.',
      Icons.redeem_rounded,
    ),
  ];

  Future<void> _continue() async {
    final items = widget.selected;
    final page = switch (_type) {
      PromotionType.flash => FlashPromotionPage(items: items),
      PromotionType.discount => DiscountPromotionPage(items: items),
      PromotionType.quantity => QuantityPromotionPage(
        items: items,
        allItems: widget.allItems,
      ),
      PromotionType.combo => ComboPromotionPage(
        items: items,
        allItems: widget.allItems,
      ),
    };
    final draft = await Navigator.of(
      context,
    ).push<PromotionDraft>(MaterialPageRoute(builder: (_) => page));
    if (draft != null && mounted) Navigator.of(context).pop(draft);
  }

  @override
  Widget build(BuildContext context) {
    final current = _options.firstWhere((option) => option.type == _type);
    return PromotionScaffold(
      title: 'Crear oferta',
      buttonLabel: 'Continuar',
      onPressed: _continue,
      children: [
        Text(
          '¿Qué tipo de promoción deseas ofrecer?',
          style: TextStyle(
            fontSize: 24,
            height: 1.15,
            fontWeight: FontWeight.w800,
            color: promoInkOf(context),
          ),
        ),
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.95,
          children: [
            for (final option in _options)
              _TypeCard(
                option: option,
                selected: option.type == _type,
                onTap: () => setState(() => _type = option.type),
              ),
          ],
        ),
        const SizedBox(height: 16),
        PromoCard(
          highlighted: true,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(current.detailIcon, color: AppColors.purple, size: 30),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      current.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: promoInkOf(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      current.description,
                      style: TextStyle(color: context.palette.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TypeOption {
  const _TypeOption(
    this.type,
    this.icon,
    this.title,
    this.subtitle,
    this.description,
    this.detailIcon,
  );

  final PromotionType type;
  final IconData icon;
  final String title;
  final String subtitle;
  final String description;
  final IconData detailIcon;
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final _TypeOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? context.palette.purpleSurface : context.palette.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppColors.purple : context.palette.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(option.icon, size: 52, color: AppColors.purple),
                    const SizedBox(height: 10),
                    Text(
                      option.title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: promoInkOf(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      option.subtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: context.palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                const Positioned(
                  top: 0,
                  right: 0,
                  child: CircleAvatar(
                    radius: 13,
                    backgroundColor: AppColors.purple,
                    child: Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
