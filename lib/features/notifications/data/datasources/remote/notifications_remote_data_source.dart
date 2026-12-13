import 'dart:developer' as developer;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/app_notification_model.dart';

class NotificationsRemoteDataSource {
  NotificationsRemoteDataSource(this._client);

  final SupabaseClient _client;

  static const String _schema = 'public';
  static const String _table = 'notifications';
  static const int _limit = 100;

  RealtimeChannel? _channel;
  String? _subscribedUserId;

  String? get currentUserId => _client.auth.currentUser?.id;

  Future<List<AppNotificationModel>> fetchNotifications() async {
    final userId = currentUserId;
    if (userId == null) return const [];

    try {
      final rows =
          await _client
                  .schema(_schema)
                  .from(_table)
                  .select()
                  .eq('user_id', userId)
                  .order('created_at', ascending: false)
                  .limit(_limit)
              as List<dynamic>;
      return rows
          .whereType<Map<String, dynamic>>()
          .map(AppNotificationModel.fromRemote)
          .toList();
    } on PostgrestException catch (error) {
      developer.log(
        'Error fetching notifications: ${error.message}',
        name: 'NotificationsRemoteDataSource',
        error: error,
      );
      throw NotificationsRemoteException(error.message);
    }
  }

  Future<void> markAsRead(String notificationId) async {
    final userId = _requireUser();
    try {
      await _client
          .schema(_schema)
          .from(_table)
          .update({'is_read': true})
          .eq('id', notificationId)
          .eq('user_id', userId);
    } on PostgrestException catch (error) {
      throw NotificationsRemoteException(error.message);
    }
  }

  Future<void> markAllAsRead() async {
    final userId = _requireUser();
    try {
      await _client
          .schema(_schema)
          .from(_table)
          .update({'is_read': true})
          .eq('user_id', userId)
          .eq('is_read', false);
    } on PostgrestException catch (error) {
      throw NotificationsRemoteException(error.message);
    }
  }

  Future<void> deleteNotification(String notificationId) async {
    final userId = _requireUser();
    try {
      await _client
          .schema(_schema)
          .from(_table)
          .delete()
          .eq('id', notificationId)
          .eq('user_id', userId);
    } on PostgrestException catch (error) {
      throw NotificationsRemoteException(error.message);
    }
  }

  /// Subscribes to realtime inserts on `public.notifications` for the current
  /// user. Unsubscribes automatically if signed out or when user changes.
  void syncRealtimeSubscription({
    required void Function(AppNotificationModel) onInsert,
  }) {
    final userId = currentUserId;
    if (userId == null) {
      unsubscribe();
      return;
    }
    if (_subscribedUserId == userId && _channel != null) return;

    unsubscribe();
    _subscribedUserId = userId;
    final channel = _client.channel('public:notifications:$userId');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: _schema,
          table: _table,
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (payload) {
            try {
              onInsert(AppNotificationModel.fromRemote(payload.newRecord));
            } catch (error) {
              developer.log(
                'Error parsing realtime notification: $error',
                name: 'NotificationsRemoteDataSource',
              );
            }
          },
        )
        .subscribe();
    _channel = channel;
  }

  void unsubscribe() {
    final channel = _channel;
    _channel = null;
    _subscribedUserId = null;
    if (channel != null) {
      _client.removeChannel(channel);
    }
  }

  String _requireUser() {
    final userId = currentUserId;
    if (userId == null) {
      throw const NotificationsRemoteException(
        'Debes iniciar sesión para gestionar notificaciones',
      );
    }
    return userId;
  }
}

class NotificationsRemoteException implements Exception {
  const NotificationsRemoteException(this.message);

  final String message;
}
