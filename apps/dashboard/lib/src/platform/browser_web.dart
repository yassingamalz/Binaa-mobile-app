import 'dart:async';
import 'dart:js_interop';

import 'browser_file.dart';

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

/// The browser's own file chooser is available.
const bool canPickFile = true;

@JS('document.createElement')
external _FileInput _createInput(JSString tag);

extension type _FileInput(JSObject _) implements JSObject {
  external set type(JSString value);
  external set accept(JSString value);
  external _FileList? get files;
  external void addEventListener(JSString name, JSFunction listener);
  external void click();
}

extension type _FileList(JSObject _) implements JSObject {
  external int get length;
  external _File? item(int index);
}

extension type _File(JSObject _) implements JSObject {
  external String get name;
  external String get type;
  external int get size;
  external JSPromise<JSArrayBuffer> arrayBuffer();
}

/// Lets the person choose one file of the types [accept]; null when they
/// close the chooser. A file above [maxBytes] is not read (BK-030).
Future<BrowserFile?> pickBrowserFile(String accept, int maxBytes) async {
  final chosen = Completer<_File?>();
  final input = _createInput('input'.toJS)
    ..type = 'file'.toJS
    ..accept = accept.toJS;
  void done(_File? f) {
    if (!chosen.isCompleted) chosen.complete(f);
  }

  input
    ..addEventListener(
      'change'.toJS,
      ((JSAny? _) {
        final files = input.files;
        done(files == null || files.length == 0 ? null : files.item(0));
      }).toJS,
    )
    ..addEventListener('cancel'.toJS, ((JSAny? _) => done(null)).toJS)
    ..click();
  final file = await chosen.future;
  if (file == null) return null;
  return (
    name: file.name,
    type: file.type,
    size: file.size,
    bytes: file.size > maxBytes
        ? null
        : (await file.arrayBuffer().toDart).toDart.asUint8List(),
  );
}
