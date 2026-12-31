// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../molecules/postino_service_row.dart';
import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';

/// The choice of the Spazio di sincronizzazione (ADR 0026), the same in the onboarding and in the Impostazioni: one row
/// per service, and [none] apart at the end where the sync can be off. A row is the action, so no button goes with it.
/// The rows reach both edges of what holds them, their marks in line with its text.
class const PostinoSyncSpacePicker({
  super.key,

  /// Una riga per servizio.
  required final List<PostinoServiceRow> services,

  /// La riga «Nessuno»; null dove non si può scegliere.
  final PostinoServiceRow? none,
}) extends StatelessWidget {
  /// Crea la lista.
  this;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, row) in services.indexed) ...[
        if (i > 0) Divider(height: PostinoBorder.borderWidthHairline, color: context.pc.listItemDivider),
        row,
      ],
      if (none case final none?) ...[
        Divider(height: PostinoBorder.borderWidthHairline, color: context.pc.listItemDivider),
        const SizedBox(height: PostinoSpacing.s2),
        none,
      ],
    ],
  );
}
