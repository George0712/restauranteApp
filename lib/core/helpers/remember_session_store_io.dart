import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

const _fileName = 'remember_session.json';

Future<File> _file() async {
  final dir = await getApplicationSupportDirectory();
  return File('${dir.path}/$_fileName');
}

Future<bool?> readRememberSession() async {
  try {
    final f = await _file();
    if (!await f.exists()) return null;
    final decoded = json.decode(await f.readAsString());
    if (decoded is! Map<String, dynamic>) return null;
    final v = decoded['remember_session'];
    return v is bool ? v : null;
  } catch (_) {
    return null;
  }
}

Future<void> writeRememberSession(bool value) async {
  final f = await _file();
  await f.parent.create(recursive: true);
  await f.writeAsString(json.encode({'remember_session': value}));
}
