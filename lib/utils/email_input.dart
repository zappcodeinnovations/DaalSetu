import 'package:flutter/services.dart';

/// Emails are typed in lowercase everywhere (the server stores them that way).
final lowerCaseEmailFormatter = TextInputFormatter.withFunction(
  (_, value) => value.copyWith(text: value.text.toLowerCase()),
);
