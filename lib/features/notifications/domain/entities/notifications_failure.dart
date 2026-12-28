import 'package:equatable/equatable.dart';

class NotificationsFailure extends Equatable implements Exception {
  const NotificationsFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];

  @override
  String toString() => 'NotificationsFailure: $message';
}
