import 'remember_session_store_io.dart' if (dart.library.html) 'remember_session_store_web.dart' as impl;

Future<bool?> readRememberSession() => impl.readRememberSession();

Future<void> writeRememberSession(bool value) => impl.writeRememberSession(value);
