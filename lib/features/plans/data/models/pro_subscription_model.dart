import '../../domain/entities/pro_subscription.dart';

class ProSubscriptionModel extends ProSubscription {
  const ProSubscriptionModel({
    required super.id,
    required super.userId,
    super.businessId,
    required super.planId,
    required super.priceBought,
    super.paymentId,
    required super.startDate,
    required super.endDate,
    super.duration = SubscriptionDuration.monthly,
    super.paymentMethod,
    super.status = SubscriptionStatus.pending,
    super.paidAt,
    required super.createdAt,
  });

  factory ProSubscriptionModel.fromRemote(Map<String, dynamic> json) {
    return ProSubscriptionModel(
      id: json['id'] as String,
      userId: (json['user_id'] as String?) ?? '',
      businessId: json['business_id'] as String?,
      planId: json['plan_id'] as String,
      priceBought: (json['price_bought'] as num?)?.toDouble() ?? 0.0,
      paymentId: json['payment_id'] as String?,
      startDate: _parseDateTime(json['start_date']) ?? DateTime.now().toUtc(),
      endDate: _parseDateTime(json['end_date']) ?? DateTime.now().toUtc(),
      duration: _parseDuration(json['duration']),
      paymentMethod: _parsePaymentMethod(json['payment_method']),
      status: _parseStatus(json['status']),
      paidAt: _parseDateTime(json['paid_at']),
      createdAt: _parseDateTime(json['created_at']) ?? DateTime.now().toUtc(),
    );
  }

  Map<String, dynamic> toRemoteMap() {
    return {
      'id': id,
      'user_id': userId,
      'business_id': businessId,
      'plan_id': planId,
      'price_bought': priceBought,
      'payment_id': paymentId,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'duration': _durationToString(duration),
      'payment_method': paymentMethod != null
          ? _paymentMethodToString(paymentMethod!)
          : null,
      'status': _statusToString(status),
      'paid_at': paidAt?.toIso8601String(),
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
    };
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString())?.toUtc();
  }

  static SubscriptionDuration _parseDuration(dynamic value) {
    switch (value?.toString()) {
      case 'quarterly':
        return SubscriptionDuration.quarterly;
      case 'annual':
        return SubscriptionDuration.annual;
      default:
        return SubscriptionDuration.monthly;
    }
  }

  static PaymentMethod? _parsePaymentMethod(dynamic value) {
    switch (value?.toString()) {
      case 'qr':
        return PaymentMethod.qr;
      case 'card':
        return PaymentMethod.card;
      default:
        return null;
    }
  }

  static SubscriptionStatus _parseStatus(dynamic value) {
    switch (value?.toString()) {
      case 'active':
        return SubscriptionStatus.active;
      case 'cancelled':
        return SubscriptionStatus.cancelled;
      case 'expired':
        return SubscriptionStatus.expired;
      default:
        return SubscriptionStatus.pending;
    }
  }

  static String _durationToString(SubscriptionDuration d) {
    switch (d) {
      case SubscriptionDuration.quarterly:
        return 'quarterly';
      case SubscriptionDuration.annual:
        return 'annual';
      case SubscriptionDuration.monthly:
        return 'monthly';
    }
  }

  static String _paymentMethodToString(PaymentMethod m) {
    switch (m) {
      case PaymentMethod.card:
        return 'card';
      case PaymentMethod.qr:
        return 'qr';
    }
  }

  static String _statusToString(SubscriptionStatus s) {
    switch (s) {
      case SubscriptionStatus.active:
        return 'active';
      case SubscriptionStatus.cancelled:
        return 'cancelled';
      case SubscriptionStatus.expired:
        return 'expired';
      case SubscriptionStatus.pending:
        return 'pending';
    }
  }
}
