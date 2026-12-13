import 'dart:async';
import 'dart:io';

import '../../domain/entities/app_notification.dart';
import '../../domain/entities/notifications_failure.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../datasources/local/notifications_local_data_source.dart';
import '../datasources/remote/notifications_remote_data_source.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl({
    required NotificationsRemoteDataSource remoteDataSource,
    required NotificationsLocalDataSource localDataSource,
  })  : _remote = remoteDataSource,
        _local = localDataSource;

  final NotificationsRemoteDataSource _remote;
  final NotificationsLocalDataSource _local;

  @override
  Stream<List<AppNotification>> watchNotifications() => _local.watchAll();

  @override
  Future<void> refresh() async {
    try {
      if (_remote.currentUserId == null) {
        _remote.unsubscribe();
        _local.clear();
        return;
      }

      _remote.syncRealtimeSubscription(onInsert: _local.upsert);
      final items = await _remote.fetchNotifications();
      _local.replaceAll(items);
    } catch (error) {
      throw _mapInfraError(error);
    }
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    try {
      await _remote.markAsRead(notificationId);
      _local.markAsRead(notificationId);
    } catch (error) {
      throw _mapInfraError(error);
    }
  }

  @override
  Future<void> markAllAsRead() async {
    try {
      await _remote.markAllAsRead();
      _local.markAllAsRead();
    } catch (error) {
      throw _mapInfraError(error);
    }
  }

  @override
  Future<void> deleteNotification(String notificationId) async {
    try {
      await _remote.deleteNotification(notificationId);
      _local.remove(notificationId);
    } catch (error) {
      throw _mapInfraError(error);
    }
  }

  NotificationsFailure _mapInfraError(Object error) {
    if (error is NotificationsFailure) return error;
    if (error is NotificationsRemoteException) {
      return NotificationsFailure(error.message);
    }
    if (error is SocketException) {
      return const NotificationsFailure('No internet connection');
    }
    if (error is TimeoutException) {
      return const NotificationsFailure('Request timed out');
    }
    return NotificationsFailure(error.toString());
  }
}
