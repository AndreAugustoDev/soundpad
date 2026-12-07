/// Helpers for `dart:io` failures.
library;

import 'dart:io';

/// The text of a [FileSystemException] worth showing to the user.
extension FileSystemExceptionDetail on FileSystemException {
  /// The operating system's description of the failure, such as "Access is denied.", or the exception's own
  /// message when the system gave none.
  String get detail => osError?.message ?? message;
}
