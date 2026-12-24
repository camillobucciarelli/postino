import 'package:equatable/equatable.dart';

/// When a Conversazione posticipata (#443) comes back to the posta in arrivo ([until]) and, once it did, when it came
/// back ([returnedAt]) and whether the Provider has it there ([moved]).
class const Snoozed({
  /// Il momento di ritorno.
  required final DateTime until,

  /// Quando è tornata; null finché aspetta.
  final DateTime? returnedAt,

  /// Se il ritorno è concluso sul Provider: in Posticipati di nuovo, ce l'ha rimessa l'utente.
  final bool moved = false,
}) extends Equatable {
  /// Crea il momento; `returnedAt` parte nullo, `moved` falso.
  this;

  /// Whether at [now] it is time to bring it back.
  bool isDue(DateTime now) => returnedAt == null && !now.isBefore(until);

  @override
  List<Object?> get props => [until, returnedAt, moved];
}
