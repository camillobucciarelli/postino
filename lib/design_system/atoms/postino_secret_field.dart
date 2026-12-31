import 'package:flutter/widgets.dart';

import '../tokens/postino_icons.dart';
import 'postino_icon_button.dart';
import 'postino_text_field.dart';

/// An obscured field with an eye beside it that shows what was typed or pasted: a long key cannot be checked
/// otherwise. It opens obscured.
class const PostinoSecretField({
  super.key,

  /// Nome del campo, mostrato sopra.
  required final String label,

  /// Testo del campo.
  required final TextEditingController controller,

  /// Nome del comando che mostra il testo.
  required final String showLabel,

  /// Nome del comando che lo nasconde.
  required final String hideLabel,

  /// Focus del campo, se lo guida chi lo usa.
  final FocusNode? focusNode,

  /// Errore sotto il campo; annunciato dallo screen reader.
  final String? error,

  /// Chiamata con Invio.
  final ValueChanged<String>? onSubmitted,
}) extends StatefulWidget {
  /// Crea il campo.
  this;

  @override
  State<PostinoSecretField> createState() => _PostinoSecretFieldState();
}

class _PostinoSecretFieldState() extends State<PostinoSecretField> {
  var _shown = false;

  @override
  Widget build(BuildContext context) => PostinoTextField(
    label: widget.label,
    controller: widget.controller,
    focusNode: widget.focusNode,
    error: widget.error,
    obscure: !_shown,
    // Shown, it is still no text to correct or to learn.
    verbatim: true,
    onSubmitted: widget.onSubmitted,
    trailing: PostinoIconButton(
      icon: _shown ? PostinoIcons.eyeOff : PostinoIcons.eye,
      label: _shown ? widget.hideLabel : widget.showLabel,
      onPressed: () => setState(() => _shown = !_shown),
    ),
  );
}
