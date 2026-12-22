import 'dart:typed_data';

/// A file chosen in the browser: name, MIME type, size in bytes, and its
/// content unless it is larger than asked for.
typedef BrowserFile = ({String name, String type, int size, Uint8List? bytes});
