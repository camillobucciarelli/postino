import 'package:equatable/equatable.dart';

/// How the save of a Regola went, once the Regola is on the Provider.
class const RuleSaved({
  /// Modificata, ma quella di prima non si è potuta cancellare: sul Provider ci sono entrambe.
  final bool oldKept = false,

  /// Le Azioni non sono arrivate a tutta la posta già arrivata.
  final bool mailFailed = false,
}) extends Equatable {
  /// Crea l'esito.
  this;

  @override
  List<Object?> get props => [oldKept, mailFailed];
}
