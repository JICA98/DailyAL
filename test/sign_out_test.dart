import 'package:dailyanimelist/api/auth/auth.dart';
import 'package:dailyanimelist/api/auth/authresp.dart';
import 'package:dailyanimelist/cache/cachemanager.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _bookmarks = 'stream-utils-book_marks-init-data';
const _history = 'stream-utils-search_history-init-data';
const _note = 'private_note - anime - 5';
const _cachedList =
    'https://api.myanimelist.net/v2/users/@me/animelist?limit=100&nsfw=0';
const _listPrefs = 'UserContentBuilder - anime-@me';

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      _bookmarks: '{"anime":[1,2]}',
      _history: '{"queries":["naruto"]}',
      _note: 'rewatch with friends',
      _cachedList: '{"data":[]}',
      _listPrefs: '{"sort":"mean"}',
    });
    FlutterSecureStorage.setMockInitialValues({});
    CacheManager.pref = null;
    prefs = await SharedPreferences.getInstance();
    CacheManager.pref = prefs;

    user = User.fromJson({});
    user.status = AuthStatus.AUTHENTICATED;
    user.authResponse = AuthResponse(accessToken: 'token');
  });

  test('keeps settings, bookmarks, history and notes after signing out',
      () async {
    await MalAuth.signOut();

    expect(prefs.getString('user'), isNotNull);
    expect(prefs.getString(_bookmarks), isNotNull);
    expect(prefs.getString(_history), isNotNull);
    expect(prefs.getString(_note), 'rewatch with friends');
  });

  test('removes cached account data and the login', () async {
    await MalAuth.signOut();

    expect(prefs.getString(_cachedList), isNull);
    expect(prefs.getString(_listPrefs), isNull);
    expect(user.status, AuthStatus.UNAUTHENTICATED);
    expect(user.authResponse?.accessToken, isNull);
  });
}
