import 'local_account_cache_stub.dart'
    if (dart.library.io) 'local_account_cache_io.dart'
    as platform;

Future<Map<String, dynamic>?> loadLocalAccount(String uid) =>
    platform.loadLocalAccount(uid);

Future<void> saveLocalAccount(String uid, Map<String, dynamic> data) =>
    platform.saveLocalAccount(uid, data);
