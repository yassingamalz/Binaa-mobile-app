import 'dart:io';

import 'package:benaa_content/benaa_content.dart';

/// `dart run benaa_content:validate [options] [content-dir]`
void main(List<String> args) {
  exitCode = runCli(args);
}
