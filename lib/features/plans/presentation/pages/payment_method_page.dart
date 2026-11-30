import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../domain/entities/plan.dart';
import '../../domain/entities/pro_subscription.dart';
import '../bloc/plans_cubit.dart';
import '../widgets/plans_wave_header.dart';
import 'payment_qr_page.dart';

/// Pantalla "Método de pago" — se abre como nueva página (Navigator.push)
/// desde el BoostBusinessPage al pulsar "Continuar".
class PaymentMethodPage extends StatelessWidget {
  const PaymentMethodPage({super.key, required this.selectedPlan});

  final Plan selectedPlan;

  static const routeName = '/payment-method';

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PlansCubit, PlansState>(
      listenWhen: (prev, curr) =>
          prev.pendingSubscription != curr.pendingSubscription ||
          (curr.error != null && prev.error != curr.error),
      listener: (context, state) {
        if (state.pendingSubscription != null &&
            state.pendingSubscription!.status == SubscriptionStatus.pending &&
            !state.isCreatingSubscription) {
          // Navegar a la pantalla de QR / confirmación
          final method = state.selectedPaymentMethod;
          if (method == PaymentMethod.qr) {
            Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => BlocProvider.value(
                  value: context.read<PlansCubit>(),
                  child: const PaymentQrPage(),
                ),
              ),
            );
          } else {
            // Tarjeta: placeholder
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Pago con tarjeta próximamente'),
                behavior: SnackBarBehavior.floating,
              ),
            );
            context.read<PlansCubit>().resetPaymentFlow();
          }
        }
        if (state.error != null) {
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              SnackBar(
                content: Text(state.error!),
                backgroundColor: Colors.redAccent,
                behavior: SnackBarBehavior.floating,
              ),
            );
          context.read<PlansCubit>().clearError();
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: context.palette.page,
          body: Column(
            children: [
              const PlansHeader(title: 'Método de pago'),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                            // Tarjeta resumen del plan
                            _PlanSummaryCard(plan: selectedPlan, state: state),
                            const SizedBox(height: 28),

                            // Selección de método de pago
                            Text(
                              'Selecciona un método de pago',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: context.palette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _PaymentMethodCard(
                              method: PaymentMethod.qr,
                              selected: state.selectedPaymentMethod,
                              label: 'Pagar con QR',
                              subtitle: 'Escanea y paga con tu app bancaria',
                              icon: Icons.qr_code_2_rounded,
                            ),
                            const SizedBox(height: 10),
                            _PaymentMethodCard(
                              method: PaymentMethod.card,
                              selected: state.selectedPaymentMethod,
                              label: 'Pagar con tarjeta',
                              subtitle: 'Débito o crédito',
                              icon: Icons.credit_card_rounded,
                              trailingWidget: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _CardBadge(
                                    label: 'VISA',
                                    color: const Color(0xFF1A1F71),
                                  ),
                                  const SizedBox(width: 6),
                                  _CardBadge(
                                    label: 'MC',
                                    color: const Color(0xFFEB001B),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 28),

                            // Selección de duración
                            Text(
                              'Selecciona la duración de tu suscripción',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: context.palette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _DurationSelector(plan: selectedPlan, state: state),

                            const SizedBox(height: 20),

                            // Badge seguridad
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.purple.withValues(alpha: 0.07),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.verified_user_rounded,
                                    color: AppColors.purple,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 10),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Pago seguro y confiable',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: context.palette.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        'Tu información está protegida',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: context.palette.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Botón Continuar
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        child: SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            onPressed: state.isCreatingSubscription
                                ? null
                                : () => context
                                      .read<PlansCubit>()
                                      .createPendingSubscription(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.purple,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: AppColors.purple
                                  .withValues(alpha: 0.5),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: state.isCreatingSubscription
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Continuar',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Widgets privados ─────────────────────────────────────────────────────────

class _PlanSummaryCard extends StatelessWidget {
  const _PlanSummaryCard({required this.plan, required this.state});

  final Plan plan;
  final PlansState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.purple.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.purple.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.purple.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.workspace_premium_rounded,
              color: AppColors.purple,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Vikus ${plan.name}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.purple,
                  ),
                ),
                Text(
                  _durationLabel(state.selectedDuration),
                  style: TextStyle(
                    fontSize: 12,
                    color: context.palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: 'Bs ${state.effectivePrice.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.purple,
                  ),
                ),
                TextSpan(
                  text: '\n/ mes',
                  style: TextStyle(
                    fontSize: 11,
                    color: context.palette.textSecondary,
                  ),
                ),
              ],
            ),
            textAlign: TextAlign.right,
          ),
        ],
      ),
    );
  }

  String _durationLabel(SubscriptionDuration d) {
    switch (d) {
      case SubscriptionDuration.quarterly:
        return 'Trimestral';
      case SubscriptionDuration.annual:
        return 'Anual';
      case SubscriptionDuration.monthly:
        return 'Mensual';
    }
  }
}

class _PaymentMethodCard extends StatelessWidget {
  const _PaymentMethodCard({
    required this.method,
    required this.selected,
    required this.label,
    required this.subtitle,
    required this.icon,
    this.trailingWidget,
  });

  final PaymentMethod method;
  final PaymentMethod selected;
  final String label;
  final String subtitle;
  final IconData icon;
  final Widget? trailingWidget;

  bool get isSelected => method == selected;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.read<PlansCubit>().selectPaymentMethod(method),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.purple.withValues(alpha: 0.07)
              : context.palette.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.purple : context.palette.border,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            _RadioDot(isSelected: isSelected),
            const SizedBox(width: 14),
            Icon(
              icon,
              color: isSelected
                  ? AppColors.purple
                  : context.palette.textSecondary,
              size: 26,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: context.palette.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: context.palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (trailingWidget != null) trailingWidget!,
          ],
        ),
      ),
    );
  }
}

class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.isSelected});

  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? AppColors.purple : context.palette.textMuted,
          width: 2,
        ),
        color: isSelected ? AppColors.purple : Colors.transparent,
      ),
      child: isSelected
          ? const Center(
              child: Icon(Icons.circle, color: Colors.white, size: 10),
            )
          : null,
    );
  }
}

class _CardBadge extends StatelessWidget {
  const _CardBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _DurationSelector extends StatelessWidget {
  const _DurationSelector({required this.plan, required this.state});

  final Plan plan;
  final PlansState state;

  @override
  Widget build(BuildContext context) {
    final options = [
      _DurationOption(
        duration: SubscriptionDuration.monthly,
        label: 'Mensual',
        price: plan.price,
        badge: null,
      ),
      _DurationOption(
        duration: SubscriptionDuration.quarterly,
        label: 'Trimestral',
        price: double.parse((plan.price * 3 * 0.83).toStringAsFixed(2)),
        badge: 'Ahorra 17%',
      ),
      _DurationOption(
        duration: SubscriptionDuration.annual,
        label: 'Anual',
        price: double.parse((plan.price * 12 * 0.67).toStringAsFixed(2)),
        badge: 'Ahorra 33%',
      ),
    ];

    return Row(
      children: options.map((opt) {
        final isSelected = state.selectedDuration == opt.duration;
        return Expanded(
          child: GestureDetector(
            onTap: () =>
                context.read<PlansCubit>().selectDuration(opt.duration),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: EdgeInsets.only(
                right: opt.duration != SubscriptionDuration.annual ? 8 : 0,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.purple : context.palette.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? AppColors.purple : context.palette.border,
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Column(
                children: [
                  if (isSelected)
                    const Icon(
                      Icons.check_circle,
                      color: Colors.white,
                      size: 18,
                    )
                  else
                    const SizedBox(height: 18),
                  const SizedBox(height: 4),
                  Text(
                    opt.label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? Colors.white
                          : context.palette.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Bs ${opt.price.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 11,
                      color: isSelected
                          ? Colors.white70
                          : context.palette.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (opt.badge != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      opt.badge!,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? Colors.white : AppColors.purple,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _DurationOption {
  const _DurationOption({
    required this.duration,
    required this.label,
    required this.price,
    required this.badge,
  });

  final SubscriptionDuration duration;
  final String label;
  final double price;
  final String? badge;
}
