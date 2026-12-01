import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../domain/entities/promotion_draft.dart';
import 'flash_offer_fields.dart';
import 'register_widgets.dart';

/// Pieces shared by the "Crear oferta" flow pages.

/// Deep purple of the flow's headers and headings.
const Color promoInk = Color(0xFF2D1065);

/// [promoInk] in light mode, regular text colour in dark mode.
Color promoInkOf(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? context.palette.textPrimary
    : promoInk;

/// Purple header bar, scrollable [children] and a pinned bottom button.
class PromotionScaffold extends StatelessWidget {
  const PromotionScaffold({
    super.key,
    required this.title,
    required this.children,
    required this.buttonLabel,
    required this.onPressed,
    this.footer,
  });

  final String title;
  final List<Widget> children;
  final String buttonLabel;
  final VoidCallback? onPressed;

  /// Shown above the button (e.g. "2 productos seleccionados").
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.page,
      appBar: AppBar(
        centerTitle: true,
        foregroundColor: Colors.white,
        backgroundColor: AppColors.purple,
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF6A2BD9), AppColors.purple],
            ),
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                children: children,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (footer != null) ...[footer!, const SizedBox(height: 12)],
                  WizardPrimaryButton(label: buttonLabel, onPressed: onPressed),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bold section heading with an optional leading purple icon.
class PromoSectionTitle extends StatelessWidget {
  const PromoSectionTitle(this.text, {super.key, this.icon, this.trailing});

  final String text;
  final IconData? icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: AppColors.purple, size: 22),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: promoInkOf(context),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Lavender rounded card used for item rows and config panels.
class PromoCard extends StatelessWidget {
  const PromoCard({
    super.key,
    required this.child,
    this.highlighted = false,
    this.padding = const EdgeInsets.all(10),
  });

  final Widget child;
  final bool highlighted;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: highlighted
            ? context.palette.purpleSurface
            : context.palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlighted
              ? AppColors.purple.withValues(alpha: 0.35)
              : context.palette.border,
        ),
      ),
      child: child,
    );
  }
}

/// Square rounded photo of an item, with an icon when there is none.
class ItemThumb extends StatelessWidget {
  const ItemThumb({super.key, required this.url, this.size = 56});

  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: context.palette.mutedFill,
      child: const Icon(Icons.inventory_2_outlined, color: AppColors.purple),
    );
    final url = this.url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: size,
        height: size,
        child: url == null
            ? placeholder
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}

/// Lavender pill with an info icon.
class PromoInfoNote extends StatelessWidget {
  const PromoInfoNote(this.text, {super.key, this.title});

  final String text;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: context.palette.purpleSurface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_rounded, color: AppColors.purple, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Text(
                    title!,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 13,
                    color: title == null
                        ? context.palette.textPrimary
                        : context.palette.textSecondary,
                    fontWeight: title == null
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Round "− value +" stepper.
class RoundStepper extends StatelessWidget {
  const RoundStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.step = 1,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final double min;
  final double step;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.palette.purpleSurface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: Icons.remove_rounded,
            onTap: value - step >= min ? () => onChanged(value - step) : null,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 28),
            child: Text(
              formatAmount(value),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          _StepButton(
            icon: Icons.add_rounded,
            onTap: () => onChanged(value + step),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkResponse(
      onTap: onTap,
      radius: 18,
      child: SizedBox(
        width: 30,
        height: 30,
        child: Icon(
          icon,
          size: 18,
          color: onTap == null ? context.palette.faint : AppColors.purple,
        ),
      ),
    );
  }
}

/// "Vigencia de …" heading followed by the date/hour pickers.
class PromoScheduleSection extends StatelessWidget {
  const PromoScheduleSection({
    super.key,
    required this.title,
    required this.editor,
    this.showRepeat = false,
  });

  final String title;
  final FlashOfferEditor editor;
  final bool showRepeat;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PromoSectionTitle(title, icon: Icons.calendar_month_rounded),
        OfferScheduleFields(editor: editor, showRepeat: showRepeat),
      ],
    );
  }
}

/// Today → a week later, 08:00–21:00.
OfferWindow defaultPromotionWindow() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return OfferWindow(
    startDate: today,
    endDate: today.add(const Duration(days: 7)),
    startTime: const TimeOfDay(hour: 8, minute: 0),
    endTime: const TimeOfDay(hour: 21, minute: 0),
  );
}

/// Snackbar for a validation problem on these pages.
void showPromoError(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Dialog to type an amount; resolves to null when cancelled.
Future<double?> askAmount(
  BuildContext context, {
  required String title,
  required double initial,
  String prefix = 'Bs ',
}) async {
  final controller = TextEditingController(text: formatAmount(initial));
  final result = await showDialog<double>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(prefixText: prefix),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.of(
            dialogContext,
          ).pop(double.tryParse(controller.text.replaceAll(',', '.'))),
          child: const Text('Aceptar'),
        ),
      ],
    ),
  );
  controller.dispose();
  return result;
}
