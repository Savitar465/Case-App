import 'package:equatable/equatable.dart';

class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
    this.businessId,
    this.offerId,
  });

  final String id;
  final String type;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;
  final String? businessId;
  final String? offerId;

  AppNotification copyWith({
    String? id,
    String? type,
    String? title,
    String? body,
    bool? isRead,
    DateTime? createdAt,
    String? businessId,
    String? offerId,
  }) {
    return AppNotification(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      businessId: businessId ?? this.businessId,
      offerId: offerId ?? this.offerId,
    );
  }

  @override
  List<Object?> get props => [
        id,
        type,
        title,
        body,
        isRead,
        createdAt,
        businessId,
        offerId,
      ];
}
