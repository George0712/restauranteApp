/// En web no persistimos esta preferencia (Firebase Auth ya gestiona sesión).
Future<bool?> readRememberSession() async => null;

Future<void> writeRememberSession(bool value) async {}
