/// What is done differently on a phone and in a browser.
library;

export 'host_phone.dart' if (dart.library.js_interop) 'host_web.dart';
