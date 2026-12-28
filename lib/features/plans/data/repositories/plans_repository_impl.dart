import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import '../../domain/entities/item_creation_permission.dart';
import '../../domain/entities/plan.dart';
import '../../domain/entities/plan_business.dart';
import '../../domain/entities/plans_failure.dart';
import '../../domain/entities/pro_subscription.dart';
import '../../domain/repositories/plans_repository.dart';
import '../datasources/remote/plans_remote_data_source.dart';

class PlansRepositoryImpl implements PlansRepository {
  PlansRepositoryImpl({required PlansRemoteDataSource remoteDataSource})
    : _remote = remoteDataSource;

  final PlansRemoteDataSource _remote;

  @override
  Future<List<Plan>> getPlans() async {
    try {
      return await _remote.fetchPlans();
    } catch (error) {
      developer.log('Plans: getPlans failed', name: 'plans.data', error: error);
      throw _mapInfraError(error);
    }
  }

  @override
  Future<List<PlanBusiness>> getMyBusinesses() async {
    try {
      return await _remote.fetchMyBusinesses();
    } catch (error) {
      developer.log(
        'Plans: getMyBusinesses failed',
        name: 'plans.data',
        error: error,
      );
      throw _mapInfraError(error);
    }
  }

  @override
  Future<ProSubscription> createPendingSubscription({
    String? businessId,
    required Plan plan,
    required SubscriptionDuration duration,
  }) async {
    try {
      return await _remote.createPendingSubscription(
        businessId: businessId,
        planId: plan.id,
        priceBought: _priceForDuration(plan.price, duration),
        duration: duration,
      );
    } catch (error) {
      developer.log(
        'Plans: createPendingSubscription failed — business=$businessId plan=${plan.id}',
        name: 'plans.data',
        error: error,
      );
      throw _mapInfraError(error);
    }
  }

  @override
  Future<ProSubscription> confirmPayment({
    required String subscriptionId,
    required PaymentMethod method,
  }) async {
    try {
      return await _remote.confirmPayment(
        subscriptionId: subscriptionId,
        method: method,
      );
    } catch (error) {
      developer.log(
        'Plans: confirmPayment failed — subscription=$subscriptionId',
        name: 'plans.data',
        error: error,
      );
      throw _mapInfraError(error);
    }
  }

  @override
  Future<ProSubscription?> getActiveSubscription() async {
    try {
      return await _remote.fetchActiveSubscription();
    } catch (error) {
      developer.log(
        'Plans: getActiveSubscription failed',
        name: 'plans.data',
        error: error,
      );
      throw _mapInfraError(error);
    }
  }

  @override
  Future<ItemCreationPermission> checkItemCreationPermission() async {
    try {
      return await _remote.checkItemCreationPermission();
    } catch (error) {
      developer.log(
        'Plans: checkItemCreationPermission failed',
        name: 'plans.data',
        error: error,
      );
      throw _mapInfraError(error);
    }
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────

  /// Precio ajustado por duración (descuentos: 17% trimestral, 33% anual).
  double _priceForDuration(double monthly, SubscriptionDuration duration) {
    switch (duration) {
      case SubscriptionDuration.quarterly:
        return double.parse((monthly * 3 * 0.83).toStringAsFixed(2));
      case SubscriptionDuration.annual:
        return double.parse((monthly * 12 * 0.67).toStringAsFixed(2));
      case SubscriptionDuration.monthly:
        return monthly;
    }
  }

  PlansFailure _mapInfraError(Object error) {
    if (error is PlansFailure) return error;
    if (error is PlansRemoteException) return PlansFailure(error.message);
    if (error is SocketException) {
      return const PlansFailure('No hay conexión a internet');
    }
    if (error is TimeoutException) {
      return const PlansFailure('La solicitud ha tardado demasiado');
    }
    return PlansFailure(error.toString());
  }
}
