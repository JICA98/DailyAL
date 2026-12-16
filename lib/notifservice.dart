import 'package:dailyanimelist/util/episode_alert_planner.dart';
import 'package:dailyanimelist/cache/cachemanager.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:async';

import 'package:dailyanimelist/api/anilist/anilist_schedule.dart';
import 'package:dailyanimelist/api/dalapi.dart';
import 'package:dailyanimelist/api/malapi.dart';
import 'package:dailyanimelist/constant.dart';
import 'package:dailyanimelist/enums.dart';
import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/screens/openscreen.dart';
import 'package:dailyanimelist/widgets/user/contentlistwidget.dart';
import 'package:dailyanimelist/util/linux_desktop_helper.dart';
import 'package:dal_commons/commons.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationChannel {
  final String channelName;
  final String channelId;
  final String channelDescription;
  NotificationChannel._({
    required this.channelName,
    required this.channelId,
    required this.channelDescription,
  });
  static NotificationChannel planToWatch() {
    return NotificationChannel._(
      channelName: 'PlanToWatch List Anime',
      channelId: 'PlanToWatch',
      channelDescription: S.current.PlanToWatchDesc,
    );
  }

  static NotificationChannel watching() {
    return NotificationChannel._(
      channelName: 'Watching List Anime',
      channelId: 'Watching',
      channelDescription: S.current.WatchingDesc,
    );
  }
}

class NotificationService {
  static final NotificationService _notificationService =
      NotificationService._internal();
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  factory NotificationService() {
    return _notificationService;
  }

  NotificationService._internal();

  final _weekMap = {
    "monday": 1,
    "tuesday": 2,
    "wednesday": 3,
    "thursday": 4,
    "friday": 5,
    "saturday": 6,
    "sunday": 7,
  };

  Future<void> init() async {
    final AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('ic_stat_name');

    tz.initializeTimeZones();

    final InitializationSettings initializationSettings =
        InitializationSettings(
            android: initializationSettingsAndroid,
            iOS: null,
            macOS: null,
            linux: LinuxInitializationSettings(defaultActionName: 'Open'));

    await flutterLocalNotificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveBackgroundNotificationResponse:
          onDidReceiveBackgroundNotificationResponse,
      onDidReceiveNotificationResponse: onDidReceiveNotificationResponse,
    );
  }

  Future<Node?> onSelectWhileAsleep() async {
    try {
      var details = await NotificationService()
          .flutterLocalNotificationsPlugin
          .getNotificationAppLaunchDetails();
      if (details?.didNotificationLaunchApp ?? false) {
        logDal('Notif launched dal');
        Node _node = Node.fromJson(
            jsonDecode(details?.notificationResponse?.payload ?? '{}'));
        logDal(_node.toJson());
        if (_node.id != null) {
          return _node;
        }
      } else {
        logDal('auto dal');
      }
    } catch (e) {
      logDal(e);
    }

    return null;
  }

  static void selectNotification(String? payload) async {
    try {
      Node _node = Node.fromJson(jsonDecode(payload ?? '{}'));

      if (_node != null) {
        logDal("--> payload works");
        if (Platform.isLinux) {
          await windowManager.show();
          await windowManager.focus();
        }
        gotoPage(
            context: MyApp.navigatorKey.currentContext!,
            newPage: OpenScreen(notifNode: _node));
      } else {
        logDal("--> null payload $_node");
      }
    } catch (e) {
      logDal("--> payload error $e");
    }
  }

  /// Alert runs share [_pendingAlertIds] and the scheduled alert slots, so
  /// they run one after another instead of overlapping.
  Future<void> _alertRuns = Future.value();

  /// A rebuild that is queued but has not started yet. Quick repeated
  /// settings changes join it instead of queueing more rebuilds.
  Future<void>? _queuedRebuild;

  Future<void> _serialized(Future<void> Function() job) {
    final run = _alertRuns.then((_) => job()).catchError((Object e) {
      logDal(e);
    });
    _alertRuns = run;
    return run;
  }

  /// Plans episode alerts once a day, or now with [force].
  Future<void> scheduledNotifcation({bool force = false}) =>
      _serialized(() => _scheduleEpisodeAlerts(force: force));

  Future<void> _scheduleEpisodeAlerts({bool force = false}) async {
    var nowDate = DateTime.now();
    await _clearLegacyRepeatingAlerts();
    if (!force && user.pref.notifPref.daySubscribed != null) {
      if (nowDate.difference(user.pref.notifPref.daySubscribed!).inDays < 1) {
        return;
      }
    }
    SearchResult? seasonResult;
    Map<int, ScheduleData>? scheduleData;
    try {
      final results = await Future.wait([
        MalApi.getCurrentSeason(
          fields: [
            "my_list_status",
            "broadcast",
            "status",
            'alternative_titles',
            'num_episodes'
          ],
          sortType: SortType.AnimeScore,
          fromCache: true,
          limit: 500,
        ),
        DalApi.i.scheduleForMalIds
      ]);
      seasonResult = results[0] as SearchResult;
      scheduleData = results[1] as Map<int, ScheduleData>;
    } catch (e) {
      logDal(e);
    }

    if (seasonResult?.data == null) return;
    scheduleData ??= {};

    try {
      _pendingAlertIds = await _loadPendingAlertIds();
      final aniList = await fetchAniListSchedule([
        for (final baseNode in seasonResult!.data!)
          if (baseNode.content?.id != null &&
              wantsEpisodeAlerts(
                (baseNode.content!.myListStatus is MyAnimeListStatus
                        ? baseNode.content!.myListStatus as MyAnimeListStatus
                        : null)
                    ?.status,
                onWatching: user.pref.notifPref.onWatchingListUpdated,
                onPlanToWatch: user.pref.notifPref.onPTWGoesToWatching,
              ))
            baseNode.content!.id!,
      ]);
      for (var baseNode in seasonResult.data!) {
        var node = baseNode.content;
        node!.title = getNodeTitle(node);
        final listStatus =
            node.myListStatus is MyAnimeListStatus ? node.myListStatus : null;
        final status = (listStatus as MyAnimeListStatus?)?.status;
        if (!wantsEpisodeAlerts(
          status,
          onWatching: user.pref.notifPref.onWatchingListUpdated,
          onPlanToWatch: user.pref.notifPref.onPTWGoesToWatching,
        )) {
          if (node.id != null) await _cancelAlertsFor(node.id!);
          continue;
        }

        String body;
        NotificationChannel channel;
        if (status!.equals("watching")) {
          body = S.current.Notif_Update_watchList;
          channel = NotificationChannel.watching();
        } else {
          body = S.current.Notif_Update_PTW;
          channel = NotificationChannel.planToWatch();
        }

        final listed = aniList[node.id];
        if (listed != null) {
          await _scheduleAlerts(
            nextEpisode: listed.first.episode,
            nextAirDate: listed.first.date,
            known: listed,
            node: node,
            nowDate: nowDate,
            body: body,
            channel: channel,
          );
        } else if (scheduleData.containsKey(node.id)) {
          final liveChart = scheduleData[node.id]!;
          await _scheduleAlerts(
            nextEpisode: liveChart.episode ?? 1,
            nextAirDate: DateTime.fromMillisecondsSinceEpoch(
                liveChart.timestamp! * 1000),
            node: node,
            nowDate: nowDate,
            body: body,
            channel: channel,
          );
        } else {
          logDal("No schedule data for ${node.title}");
          if (scheduleData.isNotEmpty &&
              (node.status?.equals('finished_airing') ?? false)) {
            await _cancelAlertsFor(node.id!);
          }
        }
      }
    } finally {
      _pendingAlertIds = null;
    }

    user.pref.notifPref.daySubscribed = nowDate;
    user.setIntance();
  }

  /// Cancels every scheduled episode alert, forgets that alerts were planned
  /// today and plans them again for the shows the settings still allow. Used
  /// when the alert settings change, so the new choice applies right away
  /// instead of at the next daily run.
  Future<void> rebuildEpisodeAlerts() {
    if (Platform.isLinux) return Future.value();
    return _queuedRebuild ??= _serialized(() {
      _queuedRebuild = null;
      return _rebuildEpisodeAlerts();
    });
  }

  Future<void> _rebuildEpisodeAlerts() async {
    final pending = await _loadPendingAlertIds();
    for (final id in pending ?? <int>{}) {
      try {
        await flutterLocalNotificationsPlugin.cancel(id: id);
      } catch (e) {
        logDal(e);
      }
    }
    user.pref.notifPref.daySubscribed = null;
    await _scheduleEpisodeAlerts(force: true);
  }

  /// Cancels every notification this app scheduled, of any kind, and plans
  /// the episode alerts again. Queued like the other alert runs, so a run
  /// already in progress cannot schedule alerts after the clear.
  Future<void> clearAndRescheduleAll() => _serialized(() async {
        await flutterLocalNotificationsPlugin.cancelAll();
        await _scheduleEpisodeAlerts(force: true);
      });

  Future<void> _scheduleAlerts({
    required int nextEpisode,
    required DateTime nextAirDate,
    List<AiringEpisode> known = const [],
    required Node node,
    required DateTime nowDate,
    required String body,
    required NotificationChannel channel,
  }) async {
    final alerts = planEpisodeAlerts(
      nextEpisode: nextEpisode,
      nextAirDate: nextAirDate,
      known: known,
      now: nowDate,
      totalEpisodes: node.numEpisodes,
      horizon: Platform.isLinux ? 1 : _alertHorizon,
    );
    for (final alert in alerts) {
      showNotification(
        serviceId: 21,
        index: alert.index,
        episode: alert.episode,
        title: "Ep: ${alert.episode} of ${node.title} is out!",
        body: body,
        node: node,
        exactDate: alert.date,
        channel: channel,
      );
    }
    await _cancelAlertSlots(
      node.id!,
      staleAlertSlots(alerts, horizon: _alertHorizon),
    );
  }

  static const _alertHorizon = 4;

  static int _notificationId(int serviceId, int nodeId, int index) =>
      serviceId * 1000000 + nodeId * 10 + index;

  /// Ids of the episode alerts that are scheduled right now. Null when they
  /// could not be read; then every slot is cancelled without looking.
  Set<int>? _pendingAlertIds;

  Future<Set<int>?> _loadPendingAlertIds() async {
    if (Platform.isLinux) return null;
    try {
      final pending =
          await flutterLocalNotificationsPlugin.pendingNotificationRequests();
      return {
        for (final request in pending)
          if (isEpisodeAlertId(request.id)) request.id,
      };
    } catch (e) {
      logDal(e);
      return null;
    }
  }

  Future<void> _cancelAlertSlots(int nodeId, Iterable<int> slots) async {
    if (Platform.isLinux) return;
    for (final slot in slots) {
      final id = _notificationId(21, nodeId, slot);
      final pending = _pendingAlertIds;
      if (pending != null && !pending.contains(id)) continue;
      try {
        await flutterLocalNotificationsPlugin.cancel(id: id);
        pending?.remove(id);
      } catch (e) {
        logDal(e);
      }
    }
  }

  Future<void> _cancelAlertsFor(int nodeId) => _cancelAlertSlots(
        nodeId,
        List.generate(_alertHorizon, (i) => i),
      );

  Future<void> _clearLegacyRepeatingAlerts() async {
    if (Platform.isLinux) return;
    const key = 'episodeAlertsV2';
    try {
      if (await CacheManager.instance.getValue(key) != null) return;
      await flutterLocalNotificationsPlugin.cancelAll();
      await CacheManager.instance.setValue(key, '1');
      user.pref.notifPref.daySubscribed = null;
    } catch (e) {
      logDal(e);
    }
  }

  static final iconPath =
      'https://play-lh.googleusercontent.com/ZR5oY99qg9mdL9EGDlP3uKDeu0icE3wCGFor3IaAL0xVXXXYQciXavnUVvXFzcQx59w=w240-h480-rw';

  void showNotification({
    int episode = 1,
    int serviceId = 21,
    int index = 0,
    Node? node,
    String? title,
    String? body,
    DateTime? exactDate,
    Duration addTime = const Duration(milliseconds: 300),
    required NotificationChannel channel,
  }) async {
    if (node?.id == null) {
      return;
    }

    if (exactDate != null && exactDate.difference(DateTime.now()).isNegative) {
      return;
    }

    logDal(
        "${_notificationId(serviceId, node!.id!, index)} -> $title - $body - scheduled for ${exactDate ?? DateTime.now().add(addTime)}");

    String? imagePath;
    FilePathAndroidBitmap? largeIconBitmap;
    if (node.mainPicture?.large != null && node.title != null) {
      imagePath = await _downloadAndSaveFile(node.mainPicture!.large!,
          node.title!.getFormattedTitleForHtml(true)!);
    }

    StyleInformation? styleInfo;
    if (imagePath != null) {
      largeIconBitmap = FilePathAndroidBitmap(imagePath);
      if (user.pref.notifPref.preferLargeImage) {
        styleInfo = BigPictureStyleInformation(
          FilePathAndroidBitmap(imagePath),
          largeIcon: largeIconBitmap,
          contentTitle: title,
          htmlFormatContentTitle: true,
          summaryText: body,
          htmlFormatSummaryText: true,
          hideExpandedLargeIcon: true,
        );
      }
    }

    try {
      if (Platform.isLinux) {
        final delay = exactDate?.difference(DateTime.now()) ?? addTime;
        if (delay.isNegative) {
          await _showLinuxNotification(
              serviceId, node, title, body, episode, imagePath);
        } else {
          Timer(delay, () async {
            await _showLinuxNotification(
                serviceId, node, title, body, episode, imagePath);
          });
        }
      } else {
        await flutterLocalNotificationsPlugin.zonedSchedule(
          id: _notificationId(serviceId, node.id!, index),
          title: _replaceTags(title) ??
              "DailyAnimeList - ${S.current.Episode_Reminder}",
          body: _replaceTags(body) ??
              "${node.title} - Episode $episode ${S.current.just_got_aired}!!",
          scheduledDate: exactDate != null
              ? tz.TZDateTime.from(exactDate, tz.local)
              : tz.TZDateTime.now(tz.local).add(addTime),
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              channel.channelId,
              channel.channelName,
              channelDescription: channel.channelDescription,
              priority: Priority.high,
              styleInformation: styleInfo,
              icon: 'ic_stat_name',
              largeIcon: largeIconBitmap,
              category: AndroidNotificationCategory.reminder,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          payload: jsonEncode(node.toJson()),
        );
      }
    } catch (e) {
      logDal(e);
    }
  }

  Future<void> _showLinuxNotification(int serviceId, Node node, String? title,
      String? body, int episode, String? imagePath) async {
    final cleanTitle =
        _replaceTags(title) ?? "DailyAnimeList - ${S.current.Episode_Reminder}";
    final cleanBody = _replaceTags(body) ??
        "${node.title} - Episode $episode ${S.current.just_got_aired}!!";

    if (LinuxDesktopHelper.hasLibNotify) {
      try {
        final iconPath = LinuxDesktopHelper.appIconPath;
        final LinuxNotificationIcon? linuxIcon =
            iconPath != null ? FilePathLinuxIcon(iconPath) : null;

        await flutterLocalNotificationsPlugin.show(
          id: serviceId * 100 + node.id!,
          title: cleanTitle,
          body: cleanBody,
          notificationDetails: NotificationDetails(
            linux: LinuxNotificationDetails(
              urgency: LinuxNotificationUrgency.normal,
              icon: linuxIcon,
            ),
          ),
          payload: jsonEncode(node.toJson()),
        );
      } catch (e) {
        logDal('Native Linux notification failed, falling back to overlay: $e');
        showToast('$cleanTitle\n$cleanBody');
      }
    } else {
      showToast('$cleanTitle\n$cleanBody');
    }
  }

  String? _replaceTags(String? body) {
    if (body == null) return null;
    return body
        .replaceAll('<b>', '')
        .replaceAll('</b>', '')
        .replaceAll('<i>', '')
        .replaceAll('</i>', '');
  }

  Future<String?> _downloadAndSaveFile(String url, String fileName) async {
    try {
      final Directory directory = await getApplicationDocumentsDirectory();
      final String filePath = '${directory.path}/$fileName';
      final http.Response response = await http.get(Uri.parse(url));
      final File file = File(filePath);
      await file.writeAsBytes(response.bodyBytes);
      return filePath;
    } catch (e) {
      logDal(e);
      return null;
    }
  }

  Future<void> askForPermission() async {
    if (Platform.isLinux) return;
    if (user.pref.notifPref.onPTWGoesToWatching ||
        user.pref.notifPref.onWatchingListUpdated) {
      final notifPerm = await Permission.notification.status;
      final alamPerm = await Permission.scheduleExactAlarm.status;
      if (notifPerm == PermissionStatus.denied ||
          alamPerm == PermissionStatus.denied) {
        bool allowed = (await showConfirmationDialog(
              alertTitle: S.current.ConfirmNotifPerm,
              desc: S.current.ConfirmNotifPermDesc,
              context: MyApp.navigatorKey.currentContext!,
            )) ??
            false;
        if (allowed) {
          allowed = await _askNotifPermissionUsingLocal();
        } else {
          user.pref.notifPref.onPTWGoesToWatching = false;
          user.pref.notifPref.onWatchingListUpdated = false;
          user.setIntance();
        }
      }
    }
  }

  Future<bool> _askNotifPermissionUsingLocal() async {
    if (Platform.isLinux) return true;
    FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();
    return ((await _getAlarmPerm(flutterLocalNotificationsPlugin)) ?? false) &&
        ((await _getNotificationPerm(flutterLocalNotificationsPlugin)) ??
            false);
  }

  Future<bool?> _getAlarmPerm(
      FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin) async {
    return await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestExactAlarmsPermission();
  }

  Future<bool?> _getNotificationPerm(
      FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin) async {
    return await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  static void onDidReceiveBackgroundNotificationResponse(
      NotificationResponse details) {
    logDal(details);
  }

  static void onDidReceiveNotificationResponse(NotificationResponse details) {
    selectNotification(details.payload);
  }
}
