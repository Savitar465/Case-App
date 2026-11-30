import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../domain/entities/pro_subscription.dart';
import '../bloc/plans_cubit.dart';
import '../widgets/plans_wave_header.dart';

/// Pantalla de pago con QR — paso final del flujo.
/// Muestra un QR estático de placeholder y un botón para simular confirmación.
class PaymentQrPage extends StatelessWidget {
  const PaymentQrPage({super.key});

  static const routeName = '/payment-qr';

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PlansCubit, PlansState>(
      listenWhen: (prev, curr) =>
          prev.subscriptionSuccess != curr.subscriptionSuccess ||
          (curr.error != null && prev.error != curr.error),
      listener: (context, state) {
        if (state.subscriptionSuccess) {
          // Cerrar todo el flujo de pago y volver al inicio
          Navigator.of(context).popUntil(
            (route) =>
                route.settings.name == '/boost-business' || route.isFirst,
          );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      state.successMessage ?? '¡Suscripción exitosa!',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              backgroundColor: AppColors.purple,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 4),
            ),
          );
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
        final sub = state.pendingSubscription;
        final plan = state.selectedPlan;

        return Scaffold(
          backgroundColor: context.palette.page,
          body: Column(
            children: [
              const PlansHeader(title: 'Pagar con QR'),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        const SizedBox(height: 20),

                        // Resumen del plan
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.purple.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.rocket_launch_rounded,
                                color: AppColors.purple,
                                size: 24,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Vikus ${plan?.name ?? 'Pro'}',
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
                              Text(
                                'Bs ${state.effectivePrice.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.purple,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 28),

                        Text(
                          'Escanea el código QR',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: context.palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // QR placeholder
                        _QrPlaceholder(subscriptionId: sub?.id ?? ''),
                        const SizedBox(height: 20),

                        // Badge estado
                        _PendingBadge(
                          isConfirming: state.isConfirmingPayment,
                          isSuccess: state.subscriptionSuccess,
                        ),
                        const SizedBox(height: 16),

                        Text(
                          'Abre tu aplicación bancaria, escanea el QR\ny realiza el pago. Vikus verificará tu transacción.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: context.palette.textSecondary,
                          ),
                        ),

                        const Spacer(),

                        // Botón "Volver" o "Ya pagué"
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () =>
                                    Navigator.of(context).maybePop(),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.purple,
                                  side: const BorderSide(
                                    color: AppColors.purple,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                ),
                                child: const Text(
                                  'Volver',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: state.isConfirmingPayment
                                    ? null
                                    : () => context
                                          .read<PlansCubit>()
                                          .confirmPayment(),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.purple,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                ),
                                child: state.isConfirmingPayment
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text(
                                        'Ya pagué',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _durationLabel(SubscriptionDuration d) {
    switch (d) {
      case SubscriptionDuration.quarterly:
        return 'Plan trimestral';
      case SubscriptionDuration.annual:
        return 'Plan anual';
      case SubscriptionDuration.monthly:
        return 'Plan mensual';
    }
  }
}

// ─── Widgets privados ─────────────────────────────────────────────────────────

class _QrPlaceholder extends StatelessWidget {
  const _QrPlaceholder({required this.subscriptionId});

  final String subscriptionId;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      height: 200,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.purple.withValues(alpha: 0.4),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.purple.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: CustomPaint(painter: _QrPatternPainter()),
    );
  }
}

/// Pinta un patrón visual tipo QR (placeholder decorativo).
class _QrPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF1A1A2E);
    final cell = size.width / 10;

    // Esquinas tipo QR
    final cornerPositions = [
      const Offset(0, 0),
      Offset(size.width - cell * 3, 0),
      Offset(0, size.height - cell * 3),
    ];
    for (final pos in cornerPositions) {
      // Marco exterior
      canvas.drawRect(Rect.fromLTWH(pos.dx, pos.dy, cell * 3, cell * 3), paint);
      // Interior blanco
      canvas.drawRect(
        Rect.fromLTWH(
          pos.dx + cell * 0.5,
          pos.dy + cell * 0.5,
          cell * 2,
          cell * 2,
        ),
        Paint()..color = Colors.white,
      );
      // Punto central
      canvas.drawRect(
        Rect.fromLTWH(pos.dx + cell, pos.dy + cell, cell, cell),
        paint,
      );
    }

    // Datos aleatorios decorativos en la zona central
    final random = [
      [3, 1],
      [5, 1],
      [7, 1],
      [4, 2],
      [6, 2],
      [8, 2],
      [3, 3],
      [5, 3],
      [7, 3],
      [4, 4],
      [6, 4],
      [3, 5],
      [5, 5],
      [7, 5],
      [4, 6],
      [6, 6],
      [3, 7],
      [5, 7],
      [7, 7],
      [4, 8],
      [6, 8],
    ];
    for (final pos in random) {
      canvas.drawRect(
        Rect.fromLTWH(pos[0] * cell, pos[1] * cell, cell * 0.9, cell * 0.9),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PendingBadge extends StatelessWidget {
  const _PendingBadge({required this.isConfirming, required this.isSuccess});

  final bool isConfirming;
  final bool isSuccess;

  @override
  Widget build(BuildContext context) {
    if (isSuccess) {
      return _Badge(
        icon: Icons.check_circle_rounded,
        label: 'Pago confirmado',
        color: Colors.green.shade600,
      );
    }
    if (isConfirming) {
      return _Badge(
        icon: Icons.hourglass_top_rounded,
        label: 'Verificando pago...',
        color: Colors.orange.shade700,
      );
    }
    return _Badge(
      icon: Icons.schedule_rounded,
      label: 'Pendiente de pago',
      color: Colors.orange.shade700,
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
