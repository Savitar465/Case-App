import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../models/plan_business_model.dart';
import '../../models/plan_model.dart';
import '../../models/pro_subscription_model.dart';
import '../../../domain/entities/item_creation_permission.dart';
import '../../../domain/entities/plan.dart';
import '../../../domain/entities/pro_subscription.dart';

class PlansRemoteDataSource {
  PlansRemoteDataSource(this._client);

  final SupabaseClient _client;

  static const String _plansTable = 'plans';
  static const String _businessesTable = 'businesses';
  static const String _subscriptionsTable = 'pro_subscriptions';
  static const String _itemsTable = 'items';
  static const String _imagesBucket = 'vikus';
  static const Uuid _uuid = Uuid();

  Future<List<PlanModel>> fetchPlans() async {
    try {
      final rows = await _client
          .from(_plansTable)
          .select()
          .eq('is_active', true)
          .order('price', ascending: true);

      return rows.map((row) => PlanModel.fromRemote(row)).toList();
    } on PostgrestException catch (error) {
      throw PlansRemoteException(error.message);
    }
  }

  Future<List<PlanBusinessModel>> fetchMyBusinesses() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const PlansRemoteException('Debes iniciar sesión para continuar');
    }

    try {
      final rows =
          await _client
                  .from(_businessesTable)
                  .select('id, name, address, is_pro, pro_expires_at, status')
                  .eq('owner_id', user.id)
                  .neq('status', 'deleted')
                  .order('created_at', ascending: false)
              as List<dynamic>;

      final businessList = rows.whereType<Map<String, dynamic>>().toList();
      if (businessList.isEmpty) return [];

      final coverImages = <String, String>{};
      try {
        final businessIds = businessList.map((b) => b['id'] as String).toList();
        final imageRows =
            await _client
                    .from('business_images')
                    .select('business_id, url, is_cover')
                    .inFilter('business_id', businessIds)
                    .order('is_cover', ascending: false)
                as List<dynamic>;

        for (final img in imageRows.whereType<Map<String, dynamic>>()) {
          final bId = img['business_id'] as String?;
          final rawUrl = img['url'] as String?;
          if (bId != null && rawUrl != null && !coverImages.containsKey(bId)) {
            coverImages[bId] = _resolveImageUrl(rawUrl) ?? rawUrl;
          }
        }
      } catch (_) {
        // Sin imágenes: continuar
      }

      return businessList.map((row) {
        final id = row['id'] as String;
        final rawExpiry = row['pro_expires_at'];
        final proExpiresAt = rawExpiry is DateTime
            ? rawExpiry
            : DateTime.tryParse(rawExpiry?.toString() ?? '')?.toUtc();

        return PlanBusinessModel(
          id: id,
          name: (row['name'] as String?) ?? 'Negocio',
          address: (row['address'] as String?) ?? '',
          imageUrl: coverImages[id],
          isPro: row['is_pro'] as bool? ?? false,
          proExpiresAt: proExpiresAt,
        );
      }).toList();
    } on PostgrestException catch (error) {
      throw PlansRemoteException(error.message);
    }
  }

  /// Crea una suscripción en estado [pending] ligada al usuario actual.
  Future<ProSubscriptionModel> createPendingSubscription({
    String? businessId,
    required String planId,
    required double priceBought,
    required SubscriptionDuration duration,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const PlansRemoteException('Debes iniciar sesión para continuar');
    }

    final now = DateTime.now().toUtc();
    // end_date provisional; se recalcula al confirmar pago mediante la función
    // SQL activate_subscription.
    final endDate = _calcEndDate(now, duration);

    try {
      final id = _uuid.v4();
      final payload = <String, dynamic>{
        'id': id,
        'user_id': user.id,
        'business_id': businessId,
        'plan_id': planId,
        'price_bought': priceBought,
        'duration': _durationStr(duration),
        'status': 'pending',
        'is_active': false,
        'start_date': now.toIso8601String(),
        'end_date': endDate.toIso8601String(),
        'created_at': now.toIso8601String(),
      };

      final response = await _client
          .from(_subscriptionsTable)
          .insert(payload)
          .select()
          .single();

      return ProSubscriptionModel.fromRemote(response);
    } on PostgrestException catch (error) {
      throw PlansRemoteException(error.message);
    }
  }

  /// Llama a la función SQL `activate_subscription` para confirmar el pago.
  Future<ProSubscriptionModel> confirmPayment({
    required String subscriptionId,
    required PaymentMethod method,
  }) async {
    try {
      await _client.rpc(
        'activate_subscription',
        params: {
          'p_subscription_id': subscriptionId,
          'p_payment_method': _methodStr(method),
        },
      );

      final response = await _client
          .from(_subscriptionsTable)
          .select()
          .eq('id', subscriptionId)
          .single();

      return ProSubscriptionModel.fromRemote(response);
    } on PostgrestException catch (error) {
      throw PlansRemoteException(error.message);
    }
  }

  /// Devuelve la suscripción activa del usuario actual (si existe).
  Future<ProSubscriptionModel?> fetchActiveSubscription() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    try {
      final rows =
          await _client
                  .from(_subscriptionsTable)
                  .select()
                  .eq('user_id', user.id)
                  .eq('status', 'active')
                  .gt('end_date', DateTime.now().toUtc().toIso8601String())
                  .order('created_at', ascending: false)
                  .limit(1)
              as List<dynamic>;

      if (rows.isEmpty) return null;
      return ProSubscriptionModel.fromRemote(
        rows.first as Map<String, dynamic>,
      );
    } on PostgrestException catch (error) {
      throw PlansRemoteException(error.message);
    }
  }

  /// Verifica si el usuario actual puede crear otro producto o servicio según
  /// su suscripción activa (o plan Básico si no tiene una).
  Future<ItemCreationPermission> checkItemCreationPermission() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const PlansRemoteException('Debes iniciar sesión para continuar');
    }

    try {
      final activeSub = await fetchActiveSubscription();
      Plan activePlan;
      if (activeSub != null) {
        final planRow = await _client
            .from(_plansTable)
            .select()
            .eq('id', activeSub.planId)
            .maybeSingle();
        if (planRow != null) {
          activePlan = PlanModel.fromRemote(planRow);
        } else {
          final isPremium = activeSub.planId.toLowerCase().contains('premium');
          activePlan = Plan(
            id: activeSub.planId,
            name: isPremium ? 'Vikus Premium' : 'Vikus Pro',
            price: activeSub.priceBought,
          );
        }
      } else {
        final freePlanRow = await _client
            .from(_plansTable)
            .select()
            .eq('is_active', true)
            .lte('price', 0)
            .order('price', ascending: true)
            .limit(1)
            .maybeSingle();
        activePlan = freePlanRow != null
            ? PlanModel.fromRemote(freePlanRow)
            : const Plan(
                id: 'default-basico',
                name: 'Básico',
                price: 0,
                maxItems: Plan.defaultFreeMaxItems,
              );
      }

      final businessRows =
          await _client
                  .from(_businessesTable)
                  .select('id')
                  .eq('owner_id', user.id)
                  .neq('status', 'deleted')
              as List<dynamic>;
      final businessIds = businessRows
          .whereType<Map<String, dynamic>>()
          .map((row) => row['id'] as String?)
          .whereType<String>()
          .toList();

      var currentCount = 0;
      if (businessIds.isNotEmpty) {
        final itemRows =
            await _client
                    .from(_itemsTable)
                    .select('id')
                    .inFilter('business_id', businessIds)
                as List<dynamic>;
        currentCount = itemRows.length;
      }

      final maxAllowed = activePlan.effectiveMaxItems;
      return ItemCreationPermission(
        canCreate: currentCount < maxAllowed,
        currentCount: currentCount,
        maxAllowed: maxAllowed,
        planName: activePlan.name,
      );
    } on PostgrestException catch (error) {
      throw PlansRemoteException(error.message);
    }
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────

  DateTime _calcEndDate(DateTime start, SubscriptionDuration duration) {
    switch (duration) {
      case SubscriptionDuration.quarterly:
        return DateTime(
          start.year,
          start.month + 3,
          start.day,
          start.hour,
          start.minute,
          start.second,
        ).toUtc();
      case SubscriptionDuration.annual:
        return DateTime(
          start.year + 1,
          start.month,
          start.day,
          start.hour,
          start.minute,
          start.second,
        ).toUtc();
      case SubscriptionDuration.monthly:
        return DateTime(
          start.year,
          start.month + 1,
          start.day,
          start.hour,
          start.minute,
          start.second,
        ).toUtc();
    }
  }

  String _durationStr(SubscriptionDuration d) {
    switch (d) {
      case SubscriptionDuration.quarterly:
        return 'quarterly';
      case SubscriptionDuration.annual:
        return 'annual';
      case SubscriptionDuration.monthly:
        return 'monthly';
    }
  }

  String _methodStr(PaymentMethod m) {
    switch (m) {
      case PaymentMethod.card:
        return 'card';
      case PaymentMethod.qr:
        return 'qr';
    }
  }

  String? _resolveImageUrl(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    return _client.storage.from(_imagesBucket).getPublicUrl(raw);
  }
}

class PlansRemoteException implements Exception {
  const PlansRemoteException(this.message);

  final String message;

  @override
  String toString() => message;
}
