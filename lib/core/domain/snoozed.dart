import 'package:equatable/equatable.dart';

/// When a Conversazione posticipata (#443) comes back to the posta in arrivo ([until]) and, once it did, when it came
/// back ([returnedAt]).
class const Snoozed({
  /// Il momento di ritorno.
  required final DateTime until,

  /// Quando è tornata; null finché aspetta.
  final DateTime? returnedAt,
}) extends Equatable {
  /// Crea il momento; `returnedAt` parte nullo.
  this;

  /// Whether at [now] it is time to bring it back.
  bool isDue(DateTime now) => returnedAt == null && !now.isBefore(until);

  @override
  List<Object?> get props => [until, returnedAt];
}
