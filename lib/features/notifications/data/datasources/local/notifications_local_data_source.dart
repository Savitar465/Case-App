import '../../../../../core/reactive/replay_subject.dart';
import '../../../domain/entities/app_notification.dart';

class NotificationsLocalDataSource {
  final Map<String, AppNotification> _cache = {};
  final ReplaySubject<List<AppNotification>> _subject =
      ReplaySubject<List<AppNotification>>(const []);

  Stream<List<AppNotification>> watchAll() => _subject.stream;

  void replaceAll(List<AppNotification> items) {
    _cache
      ..clear()
      ..addEntries(items.map((item) => MapEntry(item.id, item)));
    _emit();
  }

  void upsert(AppNotification item) {
    _cache[item.id] = item;
    _emit();
  }

  void markAsRead(String notificationId) {
    final existing = _cache[notificationId];
    if (existing == null || existing.isRead) return;
    _cache[notificationId] = existing.copyWith(isRead: true);
    _emit();
  }

  void markAllAsRead() {
    var changed = false;
    for (final entry in _cache.entries.toList()) {
      if (!entry.value.isRead) {
        _cache[entry.key] = entry.value.copyWith(isRead: true);
        changed = true;
      }
    }
    if (changed) _emit();
  }

  void remove(String notificationId) {
    if (_cache.remove(notificationId) != null) {
      _emit();
    }
  }

  void clear() {
    if (_cache.isEmpty) return;
    _cache.clear();
    _emit();
  }

  void _emit() {
    final sorted = _cache.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _subject.add(List.unmodifiable(sorted));
  }
}
