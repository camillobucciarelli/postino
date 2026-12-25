import 'package:get_it/get_it.dart';

import '../../../core/domain/inbox_repository.dart';
import '../../../core/domain/message.dart';

/// The Etichette a Regola of [accountId] can apply, by name: the folders too, which is what they are on Outlook.
Stream<List<Label>> rulesLabels(String accountId) =>
    GetIt.I<InboxRepository>().watchAllLabels().map((all) => all[accountId] ?? const []);
