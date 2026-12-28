import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/app_notification.dart';
import '../../domain/entities/notifications_failure.dart';
import '../../domain/usecases/delete_notification_use_case.dart';
import '../../domain/usecases/mark_all_notifications_read_use_case.dart';
import '../../domain/usecases/mark_notification_read_use_case.dart';
import '../../domain/usecases/refresh_notifications_use_case.dart';
import '../../domain/usecases/watch_notifications_use_case.dart';

part 'notifications_state.dart';

/// App-wide notifications: provided above `MaterialApp` so the bell badge in
/// the home header stays in sync with the notifications inbox.
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit({
    required WatchNotificationsUseCase watchNotifications,
    required RefreshNotificationsUseCase refreshNotifications,
    required MarkNotificationReadUseCase markNotificationRead,
    required MarkAllNotificationsReadUseCase markAllNotificationsRead,
    required DeleteNotificationUseCase deleteNotification,
    void Function(AppNotification)? onNewNotification,
  }) : _watchNotifications = watchNotifications,
       _refreshNotifications = refreshNotifications,
       _markNotificationRead = markNotificationRead,
       _markAllNotificationsRead = markAllNotificationsRead,
       _deleteNotification = deleteNotification,
       _onNewNotification = onNewNotification,
       super(const NotificationsState());

  final WatchNotificationsUseCase _watchNotifications;
  final RefreshNotificationsUseCase _refreshNotifications;
  final MarkNotificationReadUseCase _markNotificationRead;
  final MarkAllNotificationsReadUseCase _markAllNotificationsRead;
  final DeleteNotificationUseCase _deleteNotification;
  final void Function(AppNotification)? _onNewNotification;
  StreamSubscription<List<AppNotification>>? _subscription;

  void initialize() {
    _subscription?.cancel();
    _subscription = _watchNotifications().listen(
      (notifications) {
        if (isClosed) return;
        // Only fire OS banners for realtime arrivals after initial load, not
        // during refresh() / replaceAll() batches.
        if (state.hasLoaded && !state.isLoading && _onNewNotification != null) {
          final existingIds = state.notifications.map((n) => n.id).toSet();
          for (final item in notifications) {
            if (!item.isRead && !existingIds.contains(item.id)) {
              _onNewNotification(item);
            }
          }
        }
        emit(state.copyWith(notifications: notifications));
      },
      onError: (Object error) {
        if (!isClosed) emit(state.copyWith(error: error.toString()));
      },
    );
    refresh();
  }

  Future<void> refresh() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      await _refreshNotifications();
      if (!isClosed) emit(state.copyWith(isLoading: false, hasLoaded: true));
    } on NotificationsFailure catch (e) {
      debugPrint('NotificationsCubit: refresh failed: ${e.message}');
      if (!isClosed) {
        emit(
          state.copyWith(isLoading: false, hasLoaded: true, error: e.message),
        );
      }
    } catch (e) {
      debugPrint('NotificationsCubit: refresh failed: $e');
      if (!isClosed) {
        emit(
          state.copyWith(
            isLoading: false,
            hasLoaded: true,
            error: e.toString(),
          ),
        );
      }
    }
  }

  Future<void> markAsRead(String notificationId) async {
    try {
      await _markNotificationRead(notificationId);
    } on NotificationsFailure catch (e) {
      if (!isClosed) emit(state.copyWith(error: e.message));
    } catch (e) {
      if (!isClosed) emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> markAllAsRead() async {
    if (state.unreadCount == 0) return;
    try {
      await _markAllNotificationsRead();
    } on NotificationsFailure catch (e) {
      if (!isClosed) emit(state.copyWith(error: e.message));
    } catch (e) {
      if (!isClosed) emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> deleteNotification(String notificationId) async {
    try {
      await _deleteNotification(notificationId);
    } on NotificationsFailure catch (e) {
      if (!isClosed) emit(state.copyWith(error: e.message));
    } catch (e) {
      if (!isClosed) emit(state.copyWith(error: e.toString()));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
