import 'dart:convert';
import 'package:dailyanimelist/constant.dart';
import 'package:dailyanimelist/util/streamutils.dart';
import 'package:dailyanimelist/widgets/user/contentbuilder.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CacheManager {
  static CacheManager instance = new CacheManager();
  static SharedPreferences? pref;

  CacheManager() {
    SharedPreferences.getInstance().then((value) => pref = value);
  }

  Future<SharedPreferences> get _pref async =>
      pref ?? await SharedPreferences.getInstance();

  Future<bool> checkIfExists(String url) async {
    try {
      pref = pref ?? await SharedPreferences.getInstance();
      return pref!.containsKey(url);
    } catch (e) {
      logDal(e);
    }
    return false;
  }

  Future<dynamic> getCachedContent(String url) async {
    try {
      pref = pref ?? await SharedPreferences.getInstance();
      if (!(await checkIfExists(url))) {
        return null;
      }
      Map<String, dynamic> _map = jsonDecode(pref?.getString(url) ?? "{}");
      return _map.isEmpty ? null : _map;
    } catch (e) {
      logDal(e);
    }
    return null;
  }

  Future<bool> setCachedJson(String url, dynamic result,
      {SharedPreferences? pref}) async {
    try {
      pref = pref ?? await SharedPreferences.getInstance();
      return await pref.setString(url, jsonEncode(result));
    } catch (e) {
      logDal(e);
    }
    return false;
  }

  Future<void> resetData() async {
    pref = pref ?? await SharedPreferences.getInstance();
    await pref?.clear();
  }

  static bool _isDeviceData(String key) =>
      key == 'user' ||
      key.startsWith('stream-utils-') ||
      key.startsWith('private_note - ');

  Future<void> resetAccountData() async {
    pref = pref ?? await SharedPreferences.getInstance();
    for (final key in pref!.getKeys().toList()) {
      if (!_isDeviceData(key)) await pref!.remove(key);
    }
  }

  Future<String?> getValue(String key) async {
    return (pref ?? await SharedPreferences.getInstance()).getString(key);
  }

  Future<void> setValue(String key, String value) async {
    (pref ?? await SharedPreferences.getInstance()).setString(key, value);
  }

  Future<String?> getValueForService(String serviceName, String key) async {
    return getValue("$serviceName - $key");
  }

  Future<void> removeValueForService(String serviceName, String key) async {
    await (await _pref).remove("$serviceName - $key");
  }

  Future<String?> getValueForServiceAutoExpire(
    String serviceName,
    String key, [
    int expiresIn = 60 * 60 * 24,
  ]) async {
    final value = await getValue("$serviceName - $key");
    if (value != null) {
      final map = jsonDecode(value);
      if (map is Map) {
        final time = map["time"];
        if (time is int) {
          final now = DateTime.now().millisecondsSinceEpoch;
          expiresIn *= 1000;
          if ((now - time) < expiresIn) {
            return map['value'];
          }
        }
      }
    }
    return null;
  }

  Future<void> setValueForServiceAutoExpireIn(
      String serviceName, String key, String? value) async {
    if (value == null) {
      await pref?.remove("$serviceName - $key");
    } else {
      await setValueForService(
          serviceName,
          key,
          jsonEncode({
            "time": DateTime.now().millisecondsSinceEpoch,
            "value": value,
          }));
    }
  }

  Future<void> setValueForService(
      String serviceName, String key, String value) async {
    setValue("$serviceName - $key", value);
  }

  Future<String?> getUserImage(String? username) async {
    if (username == null) return null;
    return await CacheManager.instance
        .getValueForService("cached-user-image", username);
  }

  Future<void> setUserImage(String? username, String? url) async {
    if (username != null && url != null)
      await CacheManager.instance
          .setValueForService("cached-user-image", username, url);
  }

  Future<String> getBackUpData() async {
    final pref = await _pref;
    final allData = <String, String>{};
    
    // Fixed keys that should always be backed up
    final fixedKeys = [
      'user',
      StreamUtils.i.key(StreamType.book_marks),
      '${UserContentBuilder.serviceName} - anime-@me',
      '${UserContentBuilder.serviceName} - manga-@me',
    ];
    
    // Get all keys from SharedPreferences
    final allKeys = pref.getKeys();
    
    // Combine fixed keys with dynamic private notes
    final keysToBackup = <String>{...fixedKeys};
    
    // Add all private note keys
    for (var key in allKeys) {
      // The key format in setValueForService is "$serviceName - $key"
      // So for 'private_note', it is "private_note - 123"
      if (key.startsWith('private_note - ')) {
        keysToBackup.add(key);
      }
    }
    
    // Collect data for all keys
    for (var key in keysToBackup) {
      String? data = pref.get(key)?.toString();
      if (data != null) {
        allData[key] = data;
      }
    }
    
    return jsonEncode(allData);
  }

  Future<bool> restoreData(String data) async {
    try {
      final pref = await _pref;
      final map = jsonDecode(data);
      if (map is Map) {
        final keys = map.keys;
        for (var key in keys) {
          final value = map[key];
          if (value != null) {
            pref.setString(key, value);
          }
        }
      } else {
        throw Error();
      }
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> isFirstTime(String key) async {
    final value = await getValue(key);
    if (value == null) {
      setValue(key, "true");
      return true;
    }
    return false;
  }

  void setFirstTime(String s) {
    setValue(s, "true");
  }

  Future<void> clearAppStorage() async {
    try {
      await resetData();
      final supportDir = await getApplicationSupportDirectory();
      final cacheDir = await getApplicationCacheDirectory();
      if (supportDir.existsSync()) {
        await supportDir.delete(recursive: true);
      }
      if (cacheDir.existsSync()) {
        await cacheDir.delete(recursive: true);
      }
    } catch (e) {
      logDal(e);
      showToast(e.toString());
    }
  }
}
