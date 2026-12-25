import 'package:equatable/equatable.dart';

/// A Codice di accesso (#466): the short code a service sends by mail to let the user in, once.
class const AccessCode(
  /// What the clipboard gets: without the spaces the message may show inside it.
  final String value,
) extends Equatable {
  /// Crea un codice.
  this;

  /// How long after its message arrived the list and the notification offer it: most codes expire sooner.
  static const offeredFor = Duration(hours: 1);

  /// As it is shown: six or eight digits in two halves («482 913»), anything else as it is.
  String get grouped {
    final half = value.length ~/ 2;
    return _digits.hasMatch(value) ? '${value.substring(0, half)} ${value.substring(half)}' : value;
  }

  /// As a screen reader says it: one character at a time, not a number in the hundreds of thousands.
  String get spelled => value.split('').join(' ');

  static final _digits = RegExp(r'^(?:\d{6}|\d{8})$');

  @override
  List<Object?> get props => [value];

  /// Never the code: this may end in a log.
  @override
  bool get stringify => false;
}
