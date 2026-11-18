import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<File> _fileFor(String uid) async {
  final directory = await getApplicationSupportDirectory();
  final key = base64Url.encode(utf8.encode(uid)).replaceAll('=', '');
  return File('${directory.path}${Platform.pathSeparator}account_$key.json');
}

Future<Map<String, dynamic>?> loadLocalAccount(String uid) async {
  try {
    final file = await _fileFor(uid);
    if (!await file.exists()) return null;
    final value = jsonDecode(await file.readAsString());
    return value is Map<String, dynamic> ? value : null;
  } on FileSystemException {
    return null;
  } on FormatException {
    return null;
  }
}

Future<void> saveLocalAccount(String uid, Map<String, dynamic> data) async {
  final file = await _fileFor(uid);
  await file.parent.create(recursive: true);
  final temporary = File('${file.path}.tmp');
  await temporary.writeAsString(jsonEncode(data), flush: true);
  if (await file.exists()) await file.delete();
  await temporary.rename(file.path);
}
