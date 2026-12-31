import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/domain/result.dart';
import '../../../core/domain/s3_access.dart';
import '../../../core/domain/s3_bucket.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'bucket_draft.dart';

/// Tries the bucket of the form; `cancel` completes when the form closes first: nothing must be saved then.
typedef ConnectBucket<T extends Object> = Future<Result<T>> Function(S3Access access, Future<void> cancel);

/// «Object storage S3» (ADR 0026): endpoint, bucket and keys, the region on request, then [connect]. What it gives
/// closes the form; a failure is said in it as [explain] puts it, and what was typed stays. With [bucket] it starts
/// from that one, which [locked] does not let change. Null when the user leaves it.
Future<T?> showBucketForm<T extends Object>(
  BuildContext context, {
  required ConnectBucket<T> connect,
  required String Function(Failure failure) explain,
  S3Bucket? bucket,
  bool locked = false,
}) => showPostinoDialog<T>(
  context,
  title: context.t.bucket.title,
  child: _BucketForm<T>(connect: connect, explain: explain, bucket: bucket, locked: locked),
);

class const _BucketForm<T extends Object>({
  required final ConnectBucket<T> connect,
  required final String Function(Failure failure) explain,
  required final S3Bucket? bucket,
  required final bool locked,
}) extends StatefulWidget {
  @override
  State<_BucketForm<T>> createState() => _BucketFormState<T>();
}

class _BucketFormState<T extends Object>() extends State<_BucketForm<T>> {
  late final _draft = BucketDraft(widget.bucket);
  late var _advanced = (widget.bucket?.region ?? S3Bucket.autoRegion) != S3Bucket.autoRegion;
  var _busy = false;

  /// A failure that belongs to no field.
  String? _error;

  /// Completed as soon as the user leaves (Annulla, Esc, a tap outside), before the form has finished closing.
  final _closed = Completer<void>();

  @override
  void dispose() {
    _leave();
    _draft.dispose();
    super.dispose();
  }

  void _leave() {
    if (!_closed.isCompleted) _closed.complete();
  }

  void _showFirstWrong() {
    final field = mounted ? _draft.firstWrong : null;
    field?.requestFocus();
    // It may have the focus already, scrolled away.
    if (field?.context case final at?) unawaited(Scrollable.ensureVisible(at, alignment: 0.3));
  }

  Future<void> _connect() async {
    if (_busy) return;
    final access = _draft.validate(context.t);
    if (access == null) {
      setState(() {
        _error = null;
        _advanced |= _draft.regionError != null;
      });
      // On a small screen the field may be out of sight; the region has just been built.
      return WidgetsBinding.instance.addPostFrameCallback((_) => _showFirstWrong());
    }
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.connect(access, _closed.future);
    // Left while it was tried: a pop now would close what is under the form.
    if (!mounted || _closed.isCompleted) return;
    if (result case Ok(:final value)) return navigator.pop(value);
    setState(() {
      _busy = false;
      _error = switch (result) {
        // Backed out of changing space: the form stays as it was.
        Ok() || Err(failure: CancelledFailure()) => null,
        Err(:final failure) => widget.explain(failure),
      };
      _advanced |= result is Err<T> && result.failure == const BucketFailure(BucketProblem.region);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t.bucket;
    void submit(String _) => unawaited(_connect());
    // Under the question about changing space nothing is in progress.
    final trying = _busy && (ModalRoute.isCurrentOf(context) ?? true);
    return PopScope(
      onPopInvokedWithResult: (popped, _) {
        if (popped) _leave();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PostinoSpacing.s4,
        children: [
          PostinoSelectable(
            child: Text(t.body, style: PostinoText.preview.copyWith(color: context.pc.inkMuted)),
          ),
          PostinoTextField(
            key: const ValueKey('bucket-endpoint'),
            label: t.endpoint,
            controller: _draft.endpoint,
            focusNode: _draft.endpointFocus,
            helper: t.endpointHelper,
            error: _draft.endpointError,
            readOnly: widget.locked,
            autofocus: !widget.locked,
            verbatim: true,
            keyboardType: TextInputType.url,
            onSubmitted: submit,
          ),
          PostinoTextField(
            key: const ValueKey('bucket-name'),
            label: t.name,
            controller: _draft.name,
            focusNode: _draft.nameFocus,
            error: _draft.nameError,
            readOnly: widget.locked,
            verbatim: true,
            onSubmitted: submit,
          ),
          PostinoTextField(
            key: const ValueKey('bucket-id'),
            label: t.accessKeyId,
            controller: _draft.id,
            focusNode: _draft.idFocus,
            error: _draft.idError,
            autofocus: widget.locked,
            verbatim: true,
            onSubmitted: submit,
          ),
          // What opens and closes has its gap inside, so a closed one takes no room (#283).
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PostinoSecretField(
                key: const ValueKey('bucket-secret'),
                label: t.secretAccessKey,
                controller: _draft.secret,
                focusNode: _draft.secretFocus,
                error: _draft.secretError,
                showLabel: t.showSecret,
                hideLabel: t.hideSecret,
                onSubmitted: submit,
              ),
              Padding(
                padding: const EdgeInsets.only(top: PostinoSpacing.s4),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: MergeSemantics(
                    child: Semantics(
                      expanded: _advanced,
                      child: PostinoButton(
                        key: const ValueKey('bucket-advanced'),
                        label: t.advanced,
                        variant: PostinoButtonVariant.ghost,
                        onPressed: () => setState(() => _advanced = !_advanced),
                      ),
                    ),
                  ),
                ),
              ),
              PostinoReveal(
                duration: PostinoMotion.threadExpand,
                child: _advanced
                    ? Padding(
                        padding: const EdgeInsets.only(top: PostinoSpacing.s4),
                        child: PostinoTextField(
                          key: const ValueKey('bucket-region'),
                          label: t.region,
                          controller: _draft.region,
                          focusNode: _draft.regionFocus,
                          helper: t.regionHelper,
                          error: _draft.regionError,
                          verbatim: true,
                          onSubmitted: submit,
                        ),
                      )
                    : null,
              ),
              PostinoReveal(
                contentKey: _error,
                child: _error == null
                    ? null
                    : Padding(
                        padding: const EdgeInsets.only(top: PostinoSpacing.s4),
                        child: Semantics(
                          liveRegion: true,
                          child: PostinoBanner(
                            key: const ValueKey('bucket-error'),
                            tone: PostinoBannerTone.danger,
                            title: _error!,
                            spaced: false,
                          ),
                        ),
                      ),
              ),
            ],
          ),
          PostinoDialogActions(
            children: [
              if (trying) PostinoSpinner(label: t.connecting),
              PostinoButton(
                label: t.cancel,
                variant: PostinoButtonVariant.ghost,
                onPressed: () => Navigator.of(context).pop(),
              ),
              PostinoButton(
                key: const ValueKey('bucket-connect'),
                label: t.connect,
                onPressed: _busy ? null : _connect,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
