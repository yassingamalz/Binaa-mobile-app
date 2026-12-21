import 'dart:js_interop';

@JS('open')
external _Window? _open(JSString url, JSString target);

extension type _Window(JSObject _) implements JSObject {
  external _Document get document;
  external void print();
  external void focus();
}

extension type _Document(JSObject _) implements JSObject {
  external void open();
  external void write(JSString html);
  external void close();
}

@JS('Blob')
extension type _Blob._(JSObject _) implements JSObject {
  external factory _Blob(JSArray<JSString> parts, _BlobOptions options);
}

extension type _BlobOptions._(JSObject _) implements JSObject {
  external factory _BlobOptions({JSString type});
}

@JS('URL.createObjectURL')
external JSString _createObjectUrl(_Blob blob);

@JS('URL.revokeObjectURL')
external void _revokeObjectUrl(JSString url);

@JS('document.createElement')
external _Anchor _createElement(JSString tag);

extension type _Anchor(JSObject _) implements JSObject {
  external set href(JSString value);
  external set download(JSString value);
  external void click();
}

/// Opens [html] in a new tab and starts the browser's print dialog (print
/// or save as PDF). False when the browser blocked the tab.
bool openPrintableHtml(String html) {
  final w = _open(''.toJS, '_blank'.toJS);
  if (w == null) return false;
  w.document
    ..open()
    ..write(html.toJS)
    ..close();
  w
    ..focus()
    ..print();
  return true;
}

/// Saves [text] as a file named [fileName].
bool downloadTextFile(String fileName, String text, String mimeType) {
  final blob = _Blob([text.toJS].toJS, _BlobOptions(type: mimeType.toJS));
  final url = _createObjectUrl(blob);
  _createElement('a'.toJS)
    ..href = url
    ..download = fileName.toJS
    ..click();
  _revokeObjectUrl(url);
  return true;
}
