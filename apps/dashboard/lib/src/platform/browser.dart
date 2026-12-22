/// Browser helpers of the web dashboard: open a printable document and
/// download a file (BK-088 FR-RP-02, BK-091 export), choose a file (BK-030). Outside the browser
/// (tests, a tablet build) they return false and the screen offers a
/// fallback.
library;

export 'browser_file.dart';
export 'browser_stub.dart' if (dart.library.js_interop) 'browser_web.dart';
