import 'package:flutter/widgets.dart';

import '../../../design_system/design_system.dart';

/// What connecting a space is doing ([progress]), or why it failed ([error]); it opens and closes, [padding] inside
/// (#283).
class const SyncSpaceProgress({
  super.key,
  required final String? progress,
  required final String? error,
  final EdgeInsets padding = EdgeInsets.zero,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final banner = switch ((progress, error)) {
      (final title?, _) => PostinoBanner(
        key: const ValueKey('sync-busy'),
        tone: PostinoBannerTone.info,
        title: title,
        leading: PostinoSpinner(label: title),
      ),
      (null, final error?) => PostinoBanner(
        key: const ValueKey('sync-error'),
        tone: PostinoBannerTone.danger,
        title: error,
      ),
      _ => null,
    };
    return PostinoReveal(
      contentKey: progress ?? error,
      child: banner == null ? null : Padding(padding: padding, child: banner),
    );
  }
}
