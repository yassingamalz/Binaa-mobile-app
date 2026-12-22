import 'browser_file.dart';

/// Not in a browser: nothing to open or download.
bool openPrintableHtml(String html) => false;

/// Not in a browser: nothing to download.
bool downloadTextFile(String fileName, String text, String mimeType) => false;

/// Not in a browser: no file chooser.
const bool canPickFile = false;

Future<BrowserFile?> pickBrowserFile(String accept, int maxBytes) async => null;
