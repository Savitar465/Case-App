import 'package:equatable/equatable.dart';

enum SubscriptionDuration { monthly, quarterly, annual }

enum SubscriptionStatus { pending, active, cancelled, expired }

enum PaymentMethod { qr, card }

class ProSubscription extends Equatable {
  const ProSubscription({
    required this.id,
    required this.userId,
    this.businessId,
    required this.planId,
    required this.priceBought,
    this.paymentId,
    required this.startDate,
    required this.endDate,
    this.duration = SubscriptionDuration.monthly,
    this.paymentMethod,
    this.status = SubscriptionStatus.pending,
    this.paidAt,
    required this.createdAt,
  });

  final String id;

  /// El propietario de la suscripción es el USUARIO, no el negocio.
  final String userId;

  /// Negocio al que aplica (puede ser nulo si aún no se elige).
  final String? businessId;

  final String planId;
  final double priceBought;
  final String? paymentId;
  final DateTime startDate;
  final DateTime endDate;
  final SubscriptionDuration duration;
  final PaymentMethod? paymentMethod;
  final SubscriptionStatus status;
  final DateTime? paidAt;
  final DateTime createdAt;

  bool get isActive =>
      status == SubscriptionStatus.active && endDate.isAfter(DateTime.now());

  ProSubscription copyWith({
    String? id,
    String? userId,
    String? businessId,
    bool clearBusinessId = false,
    String? planId,
    double? priceBought,
    String? paymentId,
    DateTime? startDate,
    DateTime? endDate,
    SubscriptionDuration? duration,
    PaymentMethod? paymentMethod,
    SubscriptionStatus? status,
    DateTime? paidAt,
    DateTime? createdAt,
  }) {
    return ProSubscription(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      businessId: clearBusinessId ? null : businessId ?? this.businessId,
      planId: planId ?? this.planId,
      priceBought: priceBought ?? this.priceBought,
      paymentId: paymentId ?? this.paymentId,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      duration: duration ?? this.duration,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      status: status ?? this.status,
      paidAt: paidAt ?? this.paidAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    userId,
    businessId,
    planId,
    priceBought,
    paymentId,
    startDate,
    endDate,
    duration,
    paymentMethod,
    status,
    paidAt,
    createdAt,
  ];
}
