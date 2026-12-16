import 'dart:convert';
import 'package:dailyanimelist/constant.dart';
import 'package:dailyanimelist/util/streamutils.dart';
import 'package:dailyanimelist/widgets/user/contentbuilder.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'dart:io';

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
        return _readContentFile(url);
      }
      Map<String, dynamic> _map = jsonDecode(pref?.getString(url) ?? "{}");
      return _map.isEmpty ? null : _map;
    } catch (e) {
      logDal(e);
    }
    return null;
  }

  /// On Linux every SharedPreferences write re-encodes and rewrites the whole
  /// store, so large network responses are kept in files when the caller
  /// opts in with [allowFile].
  Future<bool> setCachedJson(String url, dynamic result,
      {SharedPreferences? pref, bool allowFile = false}) async {
    try {
      pref = pref ?? await SharedPreferences.getInstance();
      final encoded = jsonEncode(result);
      if (allowFile && encoded.length > _fileThreshold) {
        if (await _writeContentFile(url, encoded)) {
          if (pref.containsKey(url)) await pref.remove(url);
          return true;
        }
      } else if (allowFile) {
        await _deleteContentFile(url);
      }
      return await pref.setString(url, encoded);
    } catch (e) {
      logDal(e);
    }
    return false;
  }

  static const _fileThreshold = 64 * 1024;
  static const _contentFolder = 'content_cache';
  static const _contentMaxAge = Duration(days: 14);
  static const _sweepDoneKey = 'contentCacheFilesV1';

  static Future<Directory> Function() cacheDirectoryProvider =
      getApplicationCacheDirectory;

  Future<Directory> _contentDirectory() async =>
      Directory('${(await cacheDirectoryProvider()).path}/$_contentFolder');

  static final _fnvOffset = BigInt.parse('cbf29ce484222325', radix: 16);
  static final _fnvPrime = BigInt.parse('100000001b3', radix: 16);
  static final _fnvMask = BigInt.parse('ffffffffffffffff', radix: 16);

  @visibleForTesting
  static String contentFileNameFor(String key) {
    var hash = _fnvOffset;
    for (final unit in key.codeUnits) {
      hash = ((hash ^ BigInt.from(unit)) * _fnvPrime) & _fnvMask;
    }
    return '${hash.toRadixString(16).padLeft(16, '0')}.json';
  }

  Future<File> _contentFile(String key) async =>
      File('${(await _contentDirectory()).path}/${contentFileNameFor(key)}');

  Future<bool> _writeContentFile(String key, String encoded) async {
    try {
      final file = await _contentFile(key);
      await file.parent.create(recursive: true);
      final temp = File('${file.path}.tmp');
      await temp.writeAsString(encoded);
      await temp.rename(file.path);
      return true;
    } catch (e) {
      logDal(e);
      return false;
    }
  }

  Future<dynamic> _readContentFile(String key) async {
    try {
      final file = await _contentFile(key);
      if (!file.existsSync()) return null;
      final Map<String, dynamic> map = jsonDecode(await file.readAsString());
      return map.isEmpty ? null : map;
    } catch (e) {
      logDal(e);
      return null;
    }
  }

  Future<void> _deleteContentFile(String key) async {
    try {
      final file = await _contentFile(key);
      if (file.existsSync()) await file.delete();
    } catch (e) {
      logDal(e);
    }
  }

  Future<void> _deleteContentFiles() async {
    try {
      final directory = await _contentDirectory();
      if (directory.existsSync()) await directory.delete(recursive: true);
    } catch (e) {
      logDal(e);
    }
  }

  /// Drops expired content files and, once, moves large URL-keyed responses
  /// that older versions stored in preferences out of the store.
  Future<void> tidyContentCache() async {
    try {
      final directory = await _contentDirectory();
      if (directory.existsSync()) {
        final now = DateTime.now();
        for (final file in directory.listSync().whereType<File>()) {
          if (now.difference(file.lastModifiedSync()) > _contentMaxAge) {
            await file.delete();
          }
        }
      }
      final prefs = pref = pref ?? await SharedPreferences.getInstance();
      if (prefs.containsKey(_sweepDoneKey)) return;
      for (final key in prefs.getKeys().toList()) {
        if (!key.startsWith('http')) continue;
        final value = prefs.get(key);
        if (value is String && value.length > _fileThreshold) {
          await prefs.remove(key);
        }
      }
      await prefs.setString(_sweepDoneKey, 'true');
    } catch (e) {
      logDal(e);
    }
  }

  Future<void> resetData() async {
    pref = pref ?? await SharedPreferences.getInstance();
    await pref?.clear();
    await _deleteContentFiles();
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
    await _deleteContentFiles();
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
