import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../domain/entities/plan.dart';
import '../../domain/repositories/plans_repository.dart';
import '../../domain/usecases/confirm_payment_use_case.dart';
import '../../domain/usecases/create_pending_subscription_use_case.dart';
import '../../domain/usecases/get_active_subscription_use_case.dart';
import '../../domain/usecases/get_my_businesses_use_case.dart';
import '../../domain/usecases/get_plans_use_case.dart';
import '../bloc/plans_cubit.dart';
import '../widgets/plans_wave_header.dart';
import 'payment_method_page.dart';

class BoostBusinessPage extends StatelessWidget {
  const BoostBusinessPage({super.key, this.initialBusinessId});

  final String? initialBusinessId;

  static const routeName = '/boost-business';

  @override
  Widget build(BuildContext context) {
    final repo = context.read<PlansRepository>();
    return BlocProvider(
      create: (context) =>
          PlansCubit(
              getPlans: GetPlansUseCase(repo),
              getMyBusinesses: GetMyBusinessesUseCase(repo),
              createPendingSubscription: CreatePendingSubscriptionUseCase(repo),
              confirmPayment: ConfirmPaymentUseCase(repo),
              getActiveSubscription: GetActiveSubscriptionUseCase(repo),
            )
            ..loadPlans()
            ..loadMyBusinesses(preselectedBusinessId: initialBusinessId),
      child: const _BoostBusinessView(),
    );
  }
}

class _BoostBusinessView extends StatefulWidget {
  const _BoostBusinessView();

  @override
  State<_BoostBusinessView> createState() => _BoostBusinessViewState();
}

class _BoostBusinessViewState extends State<_BoostBusinessView> {
  late final PageController _pageController;
  int _currentPage = 1; // Por defecto centrado en Vikus Pro

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      initialPage: _currentPage,
      viewportFraction: 0.72,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int index, List<Plan> plans) {
    if (index < 0 || index >= plans.length) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _onSelectPlan(BuildContext context, PlansState state, Plan plan) {
    if (!state.canUpgradeTo(plan)) return;

    final cubit = context.read<PlansCubit>();
    cubit.selectPlan(plan);
    cubit.resetPaymentFlow();

    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: PaymentMethodPage(selectedPlan: plan),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PlansCubit, PlansState>(
      listenWhen: (previous, current) =>
          (current.error != null && previous.error != current.error) ||
          previous.plans != current.plans,
      listener: (context, state) {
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
        // Centrar en el siguiente plan disponible para mejorar (o en Pro/actual).
        if (state.plans.isNotEmpty) {
          final upgradeIdx = state.plans.indexWhere(state.canUpgradeTo);
          final currentIdx = state.plans.indexWhere(state.isCurrentPlan);
          final proIdx = state.plans.indexWhere(
            (p) => p.name.toLowerCase().contains('pro'),
          );
          final target = upgradeIdx >= 0
              ? upgradeIdx
              : (currentIdx >= 0 ? currentIdx : (proIdx >= 0 ? proIdx : 0));
          if (_currentPage != target && _pageController.hasClients) {
            setState(() => _currentPage = target);
            _pageController.jumpToPage(target);
          }
        }
      },
      builder: (context, state) {
        final plans = state.plans;
        final safePage = plans.isEmpty
            ? 0
            : _currentPage.clamp(0, plans.length - 1);

        return Scaffold(
          backgroundColor: context.palette.page,
          body: Column(
            children: [
              const PlansHeader(title: 'Planes Vikus'),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          children: [
                            _CarouselArrowButton(
                              icon: Icons.chevron_left_rounded,
                              enabled: plans.isNotEmpty && safePage > 0,
                              onTap: () => _goToPage(safePage - 1, plans),
                            ),
                            Expanded(
                              child: Column(
                                children: [
                                  Text(
                                    'Haz crecer tu negocio',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: context.palette.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Elige el plan que mejor se adapte a ti',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: context.palette.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _CarouselArrowButton(
                              icon: Icons.chevron_right_rounded,
                              enabled:
                                  plans.isNotEmpty &&
                                  safePage < plans.length - 1,
                              onTap: () => _goToPage(safePage + 1, plans),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      if (state.isLoading && plans.isEmpty)
                        const SizedBox(
                          height: 410,
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.purple,
                            ),
                          ),
                        )
                      else ...[
                        SizedBox(
                          height: 430,
                          child: PageView.builder(
                            controller: _pageController,
                            itemCount: plans.length,
                            onPageChanged: (index) {
                              setState(() => _currentPage = index);
                              context.read<PlansCubit>().selectPlan(
                                plans[index],
                              );
                            },
                            itemBuilder: (context, index) {
                              final plan = plans[index];
                              final isFocused = index == safePage;
                              return AnimatedScale(
                                scale: isFocused ? 1.0 : 0.9,
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                child: _PlanCarouselCard(
                                  plan: plan,
                                  isFocused: isFocused,
                                  isCurrentPlan: state.isCurrentPlan(plan),
                                  canUpgrade: state.canUpgradeTo(plan),
                                  hasActiveSubscription:
                                      state.activeSubscription?.isActive ??
                                      false,
                                  onSelect: () =>
                                      _onSelectPlan(context, state, plan),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        _CarouselDots(
                          count: plans.length,
                          currentIndex: safePage,
                        ),
                      ],

                      const SizedBox(height: 22),
                      const _VisibilityFooter(),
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

class _CarouselArrowButton extends StatelessWidget {
  const _CarouselArrowButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.palette.surface,
      shape: const CircleBorder(),
      elevation: enabled ? 2 : 0,
      shadowColor: context.palette.shadow,
      child: InkWell(
        onTap: enabled ? onTap : null,
        customBorder: const CircleBorder(),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: context.palette.border),
          ),
          child: Icon(
            icon,
            size: 22,
            color: enabled
                ? context.palette.textPrimary
                : context.palette.textMuted.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}

class _PlanCarouselCard extends StatelessWidget {
  const _PlanCarouselCard({
    required this.plan,
    required this.isFocused,
    required this.isCurrentPlan,
    required this.canUpgrade,
    required this.hasActiveSubscription,
    required this.onSelect,
  });

  final Plan plan;
  final bool isFocused;
  final bool isCurrentPlan;
  final bool canUpgrade;
  final bool hasActiveSubscription;
  final VoidCallback onSelect;

  _PlanVisualSpec _specFor(Plan plan) {
    final lower = plan.name.toLowerCase();
    final maxItems = plan.effectiveMaxItems;
    if (lower.contains('premium')) {
      return _PlanVisualSpec(
        icon: Icons.workspace_premium_rounded,
        iconColor: const Color(0xFFFFB400),
        iconBg: const Color(0xFFFFF4D6),
        isPopular: false,
        isFree: false,
        features: [
          'Hasta $maxItems productos o servicios',
          'Perfil destacado',
          'Ofertas destacadas',
          'Mayor visibilidad en resultados',
          'Soporte prioritario',
        ],
      );
    }
    if (lower.contains('pro')) {
      return _PlanVisualSpec(
        icon: Icons.rocket_launch_rounded,
        iconColor: const Color(0xFF7B2CBF),
        iconBg: const Color(0xFFF3E8FF),
        isPopular: true,
        isFree: false,
        features: [
          'Hasta $maxItems productos o servicios',
          'Perfil destacado',
          'Ofertas destacadas',
          'Mayor visibilidad en resultados',
        ],
      );
    }
    return _PlanVisualSpec(
      icon: Icons.storefront_rounded,
      iconColor: const Color(0xFF7B2CBF),
      iconBg: const Color(0xFFF3E8FF),
      isPopular: false,
      isFree: true,
      features: [
        'Hasta $maxItems productos o servicios',
        'Perfil del negocio',
        'Ofertas',
        'Ubicación en el mapa',
      ],
    );
  }

  String _formatPrice(double price) {
    if (price <= 0) return 'Bs 0';
    if (price == price.truncateToDouble()) {
      return 'Bs ${price.toInt()}';
    }
    return 'Bs ${price.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  @override
  Widget build(BuildContext context) {
    final spec = _specFor(plan);
    final highlightBorder = spec.isPopular || isFocused;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 14, left: 4, right: 4, bottom: 4),
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: highlightBorder
                  ? const Color(0xFF7B2CBF)
                  : context.palette.border,
              width: highlightBorder ? 2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: highlightBorder
                    ? AppColors.purple.withValues(alpha: 0.16)
                    : context.palette.shadow,
                blurRadius: highlightBorder ? 18 : 8,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: spec.iconBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(spec.icon, color: spec.iconColor, size: 24),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      plan.name,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: context.palette.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _formatPrice(plan.price),
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: context.palette.textPrimary,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                spec.isFree ? 'Gratis' : '/ mes',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.palette.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: ListView.separated(
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: spec.features.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.check_circle_rounded,
                            color: Color(0xFF7B2CBF),
                            size: 16,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            spec.features[idx],
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.25,
                              color: context.palette.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: canUpgrade && spec.isPopular
                    ? ElevatedButton(
                        onPressed: onSelect,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7B2CBF),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                        ),
                        child: Text(
                          hasActiveSubscription
                              ? 'Mejorar plan'
                              : 'Seleccionar plan',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    : OutlinedButton(
                        onPressed: canUpgrade ? onSelect : null,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF7B2CBF),
                          disabledForegroundColor: const Color(
                            0xFF7B2CBF,
                          ).withValues(alpha: 0.7),
                          side: BorderSide(
                            color: canUpgrade
                                ? const Color(0xFF7B2CBF)
                                : const Color(
                                    0xFF7B2CBF,
                                  ).withValues(alpha: 0.45),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                        ),
                        child: Text(
                          isCurrentPlan
                              ? 'Tu plan actual'
                              : (canUpgrade
                                    ? (hasActiveSubscription
                                          ? 'Mejorar plan'
                                          : 'Seleccionar plan')
                                    : 'No disponible'),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
        if (spec.isPopular)
          Positioned(
            top: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF7B2CBF),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF7B2CBF).withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star_rounded, color: Colors.white, size: 14),
                  SizedBox(width: 4),
                  Text(
                    'Más popular',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _PlanVisualSpec {
  const _PlanVisualSpec({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.isPopular,
    required this.isFree,
    required this.features,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final bool isPopular;
  final bool isFree;
  final List<String> features;
}

class _CarouselDots extends StatelessWidget {
  const _CarouselDots({required this.count, required this.currentIndex});

  final int count;
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final active = i == currentIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active
                ? const Color(0xFF7B2CBF)
                : AppColors.purple.withValues(alpha: 0.25),
          ),
        );
      }),
    );
  }
}

class _VisibilityFooter extends StatelessWidget {
  const _VisibilityFooter();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.purple.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.trending_up_rounded,
              color: Color(0xFF7B2CBF),
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Más visibilidad, más clientes',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: context.palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Con Vikus, llega a más personas y destaca entre los negocios de tu zona.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: context.palette.textSecondary,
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
