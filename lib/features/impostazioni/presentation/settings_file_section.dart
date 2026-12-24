import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../../core/domain/result.dart';
import '../../../core/domain/settings_file_control.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';

/// The «Esporta e importa» group (#143): the Impostazioni di Postino to a file and back, what the file holds, and the
/// outcome of the last one in a live region. Backing out of the system's dialog says nothing. Always there: it serves
/// who has no Account for «Sincronizza su…».
class const SettingsFileSection({super.key}) extends StatefulWidget {
  @override
  State<SettingsFileSection> createState() => _SettingsFileSectionState();
}

class _SettingsFileSectionState() extends State<SettingsFileSection> {
  var _busy = false;
  ({PostinoBannerTone tone, String title, String? message})? _outcome;

  Future<void> _export() => _run(GetIt.I<SettingsFileControl>().exportFile, (result) {
    final t = context.t.impostazioni;
    return switch (result) {
      Ok() => (tone: PostinoBannerTone.info, title: t.fileExported, message: null),
      Err() => (tone: PostinoBannerTone.danger, title: t.fileExportFailed, message: null),
    };
  });

  Future<void> _import() => _run(GetIt.I<SettingsFileControl>().importFile, (result) {
    final t = context.t.impostazioni;
    return switch (result) {
      Ok(:final value) => (tone: PostinoBannerTone.info, title: t.fileImported(n: value), message: null),
      Err() => (tone: PostinoBannerTone.danger, title: t.fileImportFailed, message: t.fileImportFailedBody),
    };
  });

  /// One dialog at a time; its outcome replaces the previous one.
  Future<void> _run<T>(
    Future<Result<T>> Function() job,
    ({PostinoBannerTone tone, String title, String? message}) Function(Result<T>) say,
  ) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _outcome = null;
    });
    final result = await job();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _outcome = result is Err<T> && result.failure is CancelledFailure ? null : say(result);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t.impostazioni;
    final outcome = _outcome;
    return PostinoSettingsSection(
      title: t.fileSection,
      children: [
        PostinoSettingsItem(
          key: const ValueKey('settings-export'),
          title: t.fileExport,
          subtitle: t.fileExportSubtitle,
          onTap: () => unawaited(_export()),
        ),
        PostinoSettingsItem(
          key: const ValueKey('settings-import'),
          title: t.fileImport,
          subtitle: t.fileImportSubtitle,
          onTap: () => unawaited(_import()),
        ),
        // The note in line with the rows' text, the outcome under it (as in «Sincronizza su…»).
        Padding(
          padding: const EdgeInsets.fromLTRB(PostinoSpacing.s4, PostinoSpacing.s2, PostinoSpacing.s4, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PostinoSelectable(
                child: Text(t.fileBody, style: PostinoText.caption.copyWith(color: context.pc.inkMuted)),
              ),
              PostinoReveal(
                contentKey: outcome == null ? null : ValueKey(outcome.title),
                child: outcome == null
                    ? null
                    : Padding(
                        padding: const EdgeInsets.only(top: PostinoSpacing.s2),
                        child: PostinoBanner(
                          key: const ValueKey('settings-file-outcome'),
                          tone: outcome.tone,
                          title: outcome.title,
                          message: outcome.message,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
