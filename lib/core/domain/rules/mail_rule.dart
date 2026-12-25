import 'package:equatable/equatable.dart';

import 'rule_content.dart';
import 'rule_trait.dart';

/// A Regola as it is on the Provider. One that Postino cannot express is not [editable]: it is shown, never changed
/// nor deleted.
class const MailRule({
  /// Id della Regola sul Provider.
  required final String id,

  /// Le condizioni, nell'ordine mostrato.
  required final List<RuleTrait> conditions,

  /// Le Azioni, nell'ordine mostrato.
  required final List<RuleTrait> actions,

  /// Se Postino la sa esprimere tutta, quindi modificare ed eliminare.
  required final bool editable,
}) extends Equatable {
  /// Crea la Regola.
  this;

  /// The Regola [id] that says [content].
  MailRule.of(String id, RuleContent content)
    : this(id: id, conditions: content.conditions, actions: content.actions, editable: true);

  /// What an [editable] Regola says.
  RuleContent get content => RuleContent.fromTraits([...conditions, ...actions]);

  @override
  List<Object?> get props => [id, conditions, actions, editable];
}
