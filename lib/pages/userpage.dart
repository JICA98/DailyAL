import 'dart:convert';

import 'package:dailyanimelist/api/anilist/anilist_service.dart';
import 'package:dailyanimelist/api/auth/auth.dart';
import 'package:dailyanimelist/api/credmal.dart';
import 'package:dailyanimelist/api/external_api.dart';
import 'package:dailyanimelist/api/maluser.dart';
import 'package:dailyanimelist/cache/cachemanager.dart';
import 'package:dailyanimelist/constant.dart';
import 'package:dailyanimelist/enums.dart';
import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/screens/contentdetailedscreen.dart';
import 'package:dailyanimelist/screens/generalsearchscreen.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/util/streamutils.dart';
import 'package:dailyanimelist/widgets/custombutton.dart';
import 'package:dailyanimelist/widgets/homeappbar.dart';
import 'package:dailyanimelist/widgets/listsortfilter.dart';
import 'package:dailyanimelist/widgets/loading/expandedwidget.dart';
import 'package:dailyanimelist/widgets/slivers.dart';
import 'package:dailyanimelist/widgets/togglebutton.dart';
import 'package:dailyanimelist/widgets/user/contentbuilder.dart';
import 'package:dailyanimelist/widgets/user/contenteditwidget.dart';
import 'package:dailyanimelist/widgets/user/signinpage.dart';
import 'package:dailyanimelist/widgets/user/userchart.dart';
import 'package:dailyanimelist/user/userlistcache.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

class _UserPagePref {
  int? tabIndex;
  String? category;
  String? activeListSource; // 'mal' or 'anilist'

  _UserPagePref({
    this.tabIndex,
    this.category,
    this.activeListSource,
  });

  _UserPagePref.fromJson(Map<String, dynamic> json)
      : tabIndex = json['tabIndex'],
        category = json['category'],
        activeListSource = json['activeListSource'];

  Map<String, dynamic> toJson() => {
        'tabIndex': tabIndex,
        'category': category,
        'activeListSource': activeListSource,
      };
}

List<int?> userStatusData(
  String category,
  ExternalUserProfile? externalUser,
  UserProf? userProf, [
  bool isSelf = true,
]) =>
    isSelf
        ? [
            category.equals("manga")
                ? externalUser?.statistics?.manga?.reading
                : userProf?.animeStatistics?.numItemsWatching?.toInt(),
            category.equals("manga")
                ? externalUser?.statistics?.manga?.completed
                : userProf?.animeStatistics?.numItemsCompleted?.toInt(),
            category.equals("manga")
                ? externalUser?.statistics?.manga?.onHold
                : userProf?.animeStatistics?.numItemsOnHold?.toInt(),
            category.equals("manga")
                ? externalUser?.statistics?.manga?.dropped
                : userProf?.animeStatistics?.numItemsDropped?.toInt(),
            category.equals("manga")
                ? externalUser?.statistics?.manga?.planToRead
                : userProf?.animeStatistics?.numItemsPlanToWatch?.toInt(),
          ]
        : [
            category.equals("manga")
                ? externalUser?.statistics?.manga?.reading
                : externalUser?.statistics?.anime?.watching,
            category.equals("manga")
                ? externalUser?.statistics?.manga?.completed
                : externalUser?.statistics?.anime?.completed,
            category.equals("manga")
                ? externalUser?.statistics?.manga?.onHold
                : externalUser?.statistics?.anime?.onHold,
            category.equals("manga")
                ? externalUser?.statistics?.manga?.dropped
                : externalUser?.statistics?.anime?.dropped,
            category.equals("manga")
                ? externalUser?.statistics?.manga?.planToRead
                : externalUser?.statistics?.anime?.planToWatch,
          ];

class HeaderButton extends StatelessWidget {
  final bool active;
  final VoidCallback onTap;
  final String title;
  final IconData iconData;
  const HeaderButton({
    required this.active,
    required this.onTap,
    required this.title,
    required this.iconData,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    var child = ExpandedIconAndText(title, iconData, active);
    return Padding(
        padding: EdgeInsets.only(left: 10),
        child: active
            ? ShadowButton(
                padding: EdgeInsets.symmetric(horizontal: 15.0),
                onPressed: onTap,
                child: child,
              )
            : IconButton(
                padding: EdgeInsets.zero,
                icon: child,
                onPressed: onTap,
              ));
  }
}

class ExpandedIconAndText extends StatelessWidget {
  final String title;
  final IconData iconData;
  final bool expand;
  const ExpandedIconAndText(this.title, this.iconData, this.expand, {Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: true,
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        Icon(iconData, size: 16),
        const SizedBox(
          width: 10,
        ),
        ExpandedSection(
          expand: expand,
          axis: Axis.horizontal,
          child: Center(
            child: Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }
}

class UserPage extends StatefulWidget {
  final int initalPageIndex;
  final String username;
  final String? initialStatus;
  final bool? hasExpanded;
  final String? category;
  final bool isSelf;
  final ScrollController? controller;
  const UserPage({
    this.initalPageIndex = 1,
    this.initialStatus,
    this.hasExpanded,
    this.username = "@me",
    this.category,
    this.isSelf = true,
    this.controller,
  });
  @override
  _UserPageState createState() => _UserPageState();
}

class _UserPageState extends State<UserPage> with TickerProviderStateMixin {
  _UserPagePref _userPagePref = _UserPagePref(
    tabIndex: 0,
    category: "anime",
    activeListSource: null,
  );
  bool hasOpened = false;
  bool listUpdated = false;
  UserProf? userProf;
  SearchResult? contentResult;
  List<BaseNode>? contentList;
  SearchStage research = SearchStage.notstarted;
  int pageIndex = 1;
  int socialIndex = 0;
  String username = "@me";
  Map<String, String> refreshKeyMap = {};
  ExternalUserProfile? externalUser;
  late AuthStatus previousStatus;
  Map<String, IconData> pageHeadersMap = {
    S.current.Collapse: Icons.keyboard_arrow_up,
    S.current.List: Icons.view_list_outlined,
    S.current.About: Icons.info,
    S.current.Social: Icons.people_alt,
    S.current.Favorites: Icons.favorite,
  };
  TabController? controller;
  ScrollController? scrollController;
  ScrollController? pageController;
  String? refKey;

  // Unified count map with composite keys: "mal-anime", "anilist-anime", "mal-manga", "anilist-manga"
  late StreamListener<Map<String, int?>> countListener;

  var pageSize = 300;

  // Active account for list display (MAL or AniList)
  ActiveAccount _activeListSource = ActiveAccount.mal;

  void setRefKey() {
    refKey = MalAuth.codeChallenge(10);
  }

  @override
  void initState() {
    super.initState();
    setRefKey();
    var initalIndex = 0;
    bool hasExpanded = true;
    hasOpened = false;
    pageIndex = widget.initalPageIndex;
    username = widget.username;
    hasExpanded = user.pref.detailsExpanded;
    if (widget.hasExpanded != null) {
      hasExpanded = widget.hasExpanded!;
    }
    if (username.equals("@me")) {
      pageHeadersMap[S.current.WeeklyAnime] = Icons.weekend;
    }
    scrollController = ScrollController(initialScrollOffset: hasExpanded ? 0.0 : pageHeaderSize);
    pageController = ScrollController();
    if (widget.initialStatus != null) {
      if (allListHeaders.contains(widget.initialStatus)) {
        initalIndex = allListHeaders.indexOf(widget.initialStatus!);
      }
    }
    _initTabController(initalIndex);

    previousStatus = user.status;
    startOpeningAnimation();
    Future.delayed(Duration.zero).then((value) {
      if (mounted) user.addListener(_userListener);
    });
    if (username.notEquals("@me") || user.status == AuthStatus.AUTHENTICATED) getUserData();

    _initCountMap();
    _initRefreshMap();

    // Restore active list source from cache
    _userPrefFromCache.then((_) {
      if (_userPagePref.activeListSource != null) {
        final savedSource = _userPagePref.activeListSource;
        if (savedSource == 'anilist' && user.isAniListConnected) {
          setState(() {
            _activeListSource = ActiveAccount.anilist;
          });
        } else {
          setState(() {
            _activeListSource = ActiveAccount.mal;
          });
        }
      }
    });
  }

  String get category => _userPagePref.category ?? 'anime';

  set category(String value) {
    _userPagePref.category = value;
    _updateUserPrefCache();
  }

  void _setTabListener() {
    controller?.addListener(() {
      _setTabIndexInCache(controller!.index);
    });
  }

  void _initTabController(int initalIndex) {
    _setTabController(initalIndex);
    _setTabListener();
    if (initalIndex == 0) {
      _userPrefFromCache.then((_) {
        _setTabController(_userPagePref.tabIndex ?? 0);
        _setTabListener();
      });
    }
  }

  void _setTabController(int initalIndex) {
    final previous = controller;
    controller = TabController(
        length: tabLength, vsync: this, initialIndex: initalIndex);
    if (previous != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
    }
  }

  Future<void> get _userPrefFromCache async {
    _userPagePref = _UserPagePref.fromJson(
        jsonDecode(await CacheManager.instance.getValueForService('userBuilder', 'preference-$username') ?? '{}'));

    int _tabIndex = _userPagePref.tabIndex ?? 0;
    String _category = _userPagePref.category ?? 'anime';

    if (username.equals("@me")) {
      var pref = user.pref.animeMangaPagePreferences;
      if (pref.defaultTabSelected.notEquals('none')) {
        _category = pref.defaultTabSelected;
      }
      if (pref.defaultAnimeTabSelected.notEquals('none') && _category.equals('anime')) {
        _tabIndex = _allCategoryHeaders(_category).indexOf(pref.defaultAnimeTabSelected);
      } else if (pref.defaultMangaTabSelected.notEquals('none') && _category.equals('manga')) {
        _tabIndex = _allCategoryHeaders(_category).indexOf(pref.defaultMangaTabSelected);
      }
    }

    _userPagePref = _UserPagePref(
      tabIndex: _tabIndex == -1 ? 0 : _tabIndex,
      category: _category,
      activeListSource: _userPagePref.activeListSource,
    );
  }

  void _setTabIndexInCache(int index) {
    _userPagePref.tabIndex = index;
    _updateUserPrefCache();
  }

  void _updateUserPrefCache() {
    CacheManager.instance.setValueForService('userBuilder', 'preference-$username', jsonEncode(_userPagePref));
  }

  void _initCountMap() {
    // Initialize unified count map with composite keys
    final initialMap = <String, int?>{};

    // Add entries for all combinations: mal-anime, mal-manga, anilist-anime, anilist-manga
    for (final account in ['mal', 'anilist']) {
      for (final cat in ['anime', 'manga']) {
        final statusMap = cat == 'anime' ? allAnimeStatusMap : allMangaStatusMap;
        for (final status in statusMap.keys) {
          initialMap['$account-$cat-$status'] = 0;
        }
      }
    }

    countListener = StreamListener(initialMap);
  }

  void _resetCountMap() {
    // Reset counts for current account and category
    final currentMap = countListener.currentValue ?? {};
    final prefix = '${_activeListSource.name}-$category-';

    final statusMap = category == 'anime' ? allAnimeStatusMap : allMangaStatusMap;
    for (final status in statusMap.keys) {
      currentMap['$prefix$status'] = 0;
    }

    countListener.update(currentMap);
  }

  _initRefreshMap() {
    contentTypes.forEach((type) {
      (["all", ...(type.equals("anime") ? myAnimeStatusMap : myMangaStatusMap).keys]).forEach((status) {
        refreshKeyMap['$status'] = MalAuth().getRandomString(26);
      });
    });
  }

  void getUserData() async {
    getUserProfile(refreshExternalFutures: true, fromCache: false);
  }

  startOpeningAnimation() {
    Future.delayed(Duration(milliseconds: 10)).then((value) {
      if (mounted) {
        setState(() {
          hasOpened = true;
        });
      }
    });
  }

  getUserProfile(
      {bool fromCache = true, bool refreshExternalFutures = false}) async {
    if (!fromCache & mounted) {
      setState(() {
        userProf = null;
        externalUser = null;
      });
    }
    try {
      String _username = username;
      if (username.equals("@me")) {
        userProf = await MalUser.getUserInfo(
            fields: ["anime_statistics", "manga_statistics"], username: username, fromCache: fromCache);
        _username = userProf!.name!;
        if (mounted) setState(() {});
      }
      externalUser = ((await ExternalApi.getUserInfo(
              username: _username, fromCache: fromCache))
          .data);
      if (mounted) setState(() {});
    } catch (e) {
      logDal(e);
    }
  }

  void resetData({bool profileCache = false}) {
    refreshKeyMap[currRefKey] = MalAuth().getRandomString(26);
    if (mounted) setState(() {});
    getUserProfile(fromCache: profileCache);
  }

  void changeCategory(String _category) {
    if (mounted) {
      category = _category;
      user.setIntance(updateAuth: false, shouldNotify: false);
      setState(() {});
      Future.delayed(const Duration(milliseconds: 100)).then((_) {
        _resetCountMap();
      });
    }
  }

  void changePage(int index) {
    if (mounted)
      setState(() {
        pageIndex = index;
      });
    Future.delayed(const Duration(milliseconds: 300)).then((value) {
      pageController?.animateTo(pageIndex * 160.0, duration: const Duration(milliseconds: 100), curve: Curves.ease);
    });
  }

  @override
  void didUpdateWidget(covariant UserPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.category != null && widget.category != null && widget.category!.notEquals(oldWidget.category)) {
      changeCategory(widget.category!);
    }
  }

  void _userListener() {
    if (mounted) setState(() {});
    if (user.status != previousStatus &&
        user.status == AuthStatus.AUTHENTICATED) {
      getUserData();
    }
  }

  @override
  void dispose() {
    user.removeListener(_userListener);
    super.dispose();
    controller?.dispose();
    scrollController?.dispose();
    pageController?.dispose();
    countListener.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: hasOpened ? 1 : 0,
      duration: Duration(milliseconds: 300),
      child: (username.notEquals("@me") || user.status == AuthStatus.AUTHENTICATED) ? userPaged() : _notAuthPage(),
    );
  }

  Widget _notAuthPage() {
    return Scaffold(
      body: SigninWidget(),
      appBar: PreferredSize(
          preferredSize: Size(double.infinity, kToolbarHeight),
          child: Padding(
            padding: const EdgeInsets.only(top: 35.0),
            child: AppBarHome(),
          )),
    );
  }

  static const int collapseIndex = 0;
  double get bottomSize => isListPage ? 150 : kToolbarHeight;
  double get bodySize => isListPage ? 170 : 80;
  bool get isListPage => pageIndex == 1;
  bool get isSocialPage => pageIndex == 3;
  double get pageHeaderSize => isListPage ? 420 : 350;
  List<String> get allListHeaders => ["all", ...(category.equals("anime") ? myAnimeStatusMap : myMangaStatusMap).keys];

  List<String> _allCategoryHeaders(String c) {
    return ["all", ...(c.equals("anime") ? myAnimeStatusMap : myMangaStatusMap).keys];
  }

  List<String> displayHeaders(List<int?> data) => [
        ...(category.equals("anime") ? allAnimeStatusMap : allMangaStatusMap)
            .values
            .toList()
            .asMap()
            .entries
            .map((m) => '${m.value} (${data[m.key] ?? 0})')
      ];
  int get tabLength => isListPage ? allListHeaders.length : 1;
  String get currRefKey => allListHeaders[controller!.index];

  String get actualUsername =>
      externalUser?.username ?? userProf?.name ?? username;

  int? get userId => userProf?.id ?? externalUser?.malId;
  bool get callExternalApi => actualUsername.notEquals('@me');

  Widget userPaged() {
    if (!widget.isSelf) {
      return Stack(
        children: [_otherUserView(), _floatingCategoryChangeWIdget()],
      );
    }
    return NestedScrollView(
      key: PageStorageKey('${widget.username}'),
      headerSliverBuilder: (context, innerBoxIsScrolled) => [_appBar(innerBoxIsScrolled)],
      body: _tabBarView(),
    );
  }

  Positioned _floatingCategoryChangeWIdget() {
    return Positioned(
      bottom: 20,
      left: 20,
      child: FloatingActionButton.extended(
        backgroundColor: Theme.of(context).canvasColor,
        elevation: 6.0,
        onPressed: () {},
        label: _categoryChangeWidget(),
      ),
    );
  }

  NestedScrollView _otherUserView() {
    return NestedScrollView(
      controller: widget.controller,
      headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) => [SliverWrapper(animeBodyHeader())],
      body: _tabBarView(),
    );
  }

  /// Desktop adds a Scrollbar to every list, which asserts when the parent's
  /// controller is shared with the tab lists; touch keeps the original wiring.
  bool get _isDesktop => const {
        TargetPlatform.linux,
        TargetPlatform.windows,
        TargetPlatform.macOS,
      }.contains(defaultTargetPlatform);

  TabBarView _tabBarView() {
    // Use a key that includes the active list source to force rebuild when switching accounts
    return TabBarView(
      key: ValueKey('${_activeListSource.name}-$category'),
      controller: controller,
      children: allListHeaders
          .map(
            (e) => UserContentBuilder(
              // Use different keys for MAL and AniList to prevent cache sharing
              key: PageStorageKey('${_activeListSource.name}-$category-$e-${username}'),
              category: category,
              username: username,
              refreshKey: refreshKeyMap[e],
              listPadding:
                  widget.isSelf ? null : const EdgeInsets.only(top: 60.0),
              controller: _isDesktop ? null : widget.controller,
              customFuture: (input) => _getContentListFuture(input, e),
              countChange: (count) async => _updateChange(e, count),
            ),
          )
          .toList(),
    );
  }

  void _updateChange(String e, int count) {
    try {
      final userContentCountMap = _listener.currentValue;
      if (userContentCountMap != null) {
        // Use composite key: account-category-status
        final key = '${_activeListSource.name}-$category-$e';
        userContentCountMap[key] = count;
        _listener.update(userContentCountMap);
      }
    } catch (e) {
      logDal(e);
    }
  }

  Future<List<BaseNode>> _getContentListFuture(
    CustomSearchInput input,
    String e,
  ) async {
    final status = "all".equals(e) ? null : e;
    final sortFilterDisplay = input.sortFilterDisplay;
    Future<SearchResult> future;

    // Check if we should use AniList API
    if (_shouldUseAniList()) {
      logDal('Using AniList API');
      final page = (input.offset ~/ pageSize) + 1;
      future = AniListService.getUserMediaList(
        category: category,
        status: status,
        limit: pageSize,
        page: page,
        sort: sortFilterDisplay.sort.value,
      );
    } else {
      // Use MAL API (existing logic)
      bool _canBeFetchedFromAPI = canBeFetchedFromAPI(category, sortFilterDisplay);
      if (_canBeFetchedFromAPI) {
        logDal('Using mal api');
        future = MalUser.getMyContentList(
          limit: pageSize,
          fromCache: input.fromCache,
          category: category,
          sortType: input.sortFilterDisplay.sort.value,
          offset: input.offset,
          username: widget.username,
          status: status,
          fields: [],
        );
      } else {
        logDal('using whole pagination output');
        if (input.offset > 0) return [];
        final orderMap = category.equals('anime') ? animeListDefaultOrderMap : mangaListDefaultOrderMap;
        var orderMapContains = orderMap.containsKey(sortFilterDisplay.sort.value);
        List<String> fieldList = getFieldsFromSortFilter(orderMapContains, sortFilterDisplay, category);
        bool fromCache = shouldGetFromCacheBasedOnPrevInput(input);
        future = MalUser.getAllUserList(
          widget.username,
          category,
          status: status,
          sortType: orderMapContains ? sortFilterDisplay.sort.value : null,
          fromCache: fromCache,
          fields: fieldList.isEmpty ? null : fieldList.join(','),
        );
      }
    }

    final contentResult = await future;
    if (input.offset > 0 && contentResult.data == null) {
      throw Exception('Could not load the list from ${input.offset}');
    }
    var list = contentResult.data ?? [];
    if (widget.isSelf && !_shouldUseAniList()) {
      UserListCache.updateCache(list, category);
    }
    bool isSorted = false;
    final _isAnime = category.equals('anime');
    final orderMap = _isAnime ? animeListDefaultOrderMap : mangaListDefaultOrderMap;
    var sortValue = sortFilterDisplay.sort.value;
    if (orderMap.containsKey(sortValue)) {
      isSorted = true;
      var defaultOrder = orderMap[sortValue] == sortFilterDisplay.sort.order;
      if (!defaultOrder) {
        list = list.reversed.toList();
      }
    }
    if (!canTitleSortingBeDoneUsingApi(sortFilterDisplay)) {
      isSorted = false;
    }
    return await getSortedFilteredData(
      list,
      _shouldUseAniList() ? true : canBeFetchedFromAPI(category, sortFilterDisplay),
      sortFilterDisplay,
      category,
      isSorted: isSorted,
    );
  }

  bool _shouldUseAniList() {
    return _activeListSource == ActiveAccount.anilist && user.isAniListConnected && widget.username.equals("@me");
  }

  bool get _showListSourceToggle {
    return widget.username.equals("@me") && user.status == AuthStatus.AUTHENTICATED && user.isAniListConnected;
  }

  StreamListener<Map<String, int?>> get _listener => countListener;

  SliverAppBar _appBar(bool innerBoxIsScrolled) {
    return SliverAppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: kToolbarHeight,
      forceElevated: innerBoxIsScrolled,
      actions: _showListSourceToggle
          ? null // No actions when both accounts connected
          : <Widget>[
              // Show search icon when only one account
              IconButton(
                icon: Icon(Icons.search),
                onPressed: () => navigateTo(
                  context,
                  GeneralSearchScreen(category: category),
                ),
              ),
            ],
      pinned: true,
      floating: true,
      title: widget.isSelf
          ? (_showListSourceToggle
              ? _buildTopBarWidget() // Direct widget without AppBarHome
              : AppBarHome(titleWidget: _categoryChangeWidget()))
          : SB.z,
      titleSpacing: 0.0,
      bottom: animeBodyHeader(),
    );
  }

  Widget _buildTopBarWidget() {
    // Show MAL/AniList toggle and Anime/Manga toggle
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _listSourceToggle(),
          _categoryChangeWidget(),
        ],
      ),
    );
  }

  Widget _listSourceToggle() {
    return SegmentedButton<ActiveAccount>(
      segments: <ButtonSegment<ActiveAccount>>[
        ButtonSegment<ActiveAccount>(
          value: ActiveAccount.mal,
          icon: Image.asset(
            'assets/images/mal-icon.png',
            width: 20,
            height: 20,
          ),
        ),
        ButtonSegment<ActiveAccount>(
          value: ActiveAccount.anilist,
          icon: Image.asset(
            'assets/images/anilist.png',
            width: 20,
            height: 20,
          ),
        ),
      ],
      selected: {_activeListSource},
      showSelectedIcon: false,
      style: ButtonStyle(
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onSelectionChanged: (Set<ActiveAccount> selection) {
        if (mounted) {
          setState(() {
            _activeListSource = selection.first;
          });
          // Persist preference
          user.pref.preferAniList = _activeListSource == ActiveAccount.anilist;
          user.setIntance(updateAuth: false);
          // Save to user page preference cache
          _userPagePref.activeListSource = _activeListSource.name;
          _updateUserPrefCache();
          // Reset count map to clear old counts
          _resetCountMap();
          // Refresh all tabs
          allListHeaders.forEach((status) {
            refreshKeyMap[status] = MalAuth().getRandomString(26);
          });
        }
      },
    );
  }

  Widget _categoryChangeWidget() {
    return ButtonSwitch(
      isLeftSelected: category.equals('anime'),
      leftText: 'Anime',
      rightText: 'Manga',
      onLeft: () => changeCategory('anime'),
      onRight: () => changeCategory('manga'),
    );
  }

  Widget get userHeader {
    return FlexibleSpaceBar(
      centerTitle: true,
      collapseMode: CollapseMode.parallax,
      background: Column(children: [
        const SizedBox(height: 100),
        userProfile(),
        pageChangeWidget(),
      ]),
    );
  }

  Widget body(Widget child) {
    return SafeArea(
      top: false,
      bottom: false,
      child: Builder(
        builder: (_) => Padding(padding: EdgeInsets.only(top: bodySize), child: child),
      ),
    );
  }

  Widget userProfile() {
    return Padding(
      padding: EdgeInsets.only(bottom: 20),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(13),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          mainAxisSize: MainAxisSize.max,
          children: [
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    height: 10,
                  ),
                  UserChart(
                    height: 140,
                    width: 140,
                    showTitle: true,
                    username: (userProf?.name ?? externalUser?.username),
                    gender: userProf?.gender ?? externalUser?.gender,
                    data: _userStatusData,
                    category: category,
                    imageUrl: userimageUrl,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (externalUser?.location != null &&
                      externalUser!.location!.isNotBlank)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.location_on_rounded,
                          size: 16,
                        ),
                        Container(
                          constraints: BoxConstraints(maxWidth: 120),
                          child: ToolTipButton(
                            message: "${externalUser?.location ?? "?"}",
                            padding: EdgeInsets.only(left: 5),
                            child: title("${externalUser?.location ?? "?"}",
                                textOverflow: TextOverflow.ellipsis),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(
                    height: 10,
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      title(externalUser?.username ?? userProf?.name ?? username,
                          opacity: 1, fontSize: 20),
                      if (actualUsername.isNotBlank &&
                          !actualUsername.equals("@me"))
                        ToolTipButton(
                          message: S.current.Open_In_Browser,
                          onTap: () => launchURLWithConfirmation(
                            '${CredMal.htmlEnd}profile/$actualUsername',
                            context: context,
                          ),
                          child: Icon(
                            Icons.open_in_new,
                            size: 12,
                          ),
                        )
                    ],
                  ),
                  const SizedBox(
                    height: 15,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        height: 16,
                        child: Image.asset("assets/images/star.png"),
                      ),
                      const SizedBox(
                        width: 5,
                      ),
                      RichText(
                        overflow: TextOverflow.ellipsis,
                        text: TextSpan(
                            text: (category.equals("anime")
                                    ? (externalUser?.statistics?.anime?.meanScore
                                            ?.toStringAsFixed(2) ??
                                        userProf?.animeStatistics?.meanScore
                                            ?.toStringAsFixed(2) ??
                                        "?")
                                    : (externalUser?.statistics?.manga?.meanScore
                                            ?.toStringAsFixed(2) ??
                                        "?")) +
                                " ",
                            style: TextStyle(fontSize: 18),
                            children: [
                              TextSpan(
                                text: "(" +
                                    (category.equals("anime")
                                        ? (externalUser?.statistics?.anime
                                                ?.totalEntries
                                                ?.toStringAsFixed(0) ??
                                            userProf?.animeStatistics?.numItems
                                                ?.toStringAsFixed(0) ??
                                            "?")
                                        : (externalUser?.statistics?.manga
                                                ?.totalEntries
                                                ?.toStringAsFixed(0) ??
                                            "?")) +
                                    " entries)",
                                style: TextStyle(fontSize: 12),
                              )
                            ]),
                      ),
                    ],
                  ),
                  const SizedBox(
                    height: 15,
                  ),
                  title((category.equals("anime")
                          ? (externalUser?.statistics?.anime?.daysWatched
                                  ?.toStringAsFixed(2) ??
                              userProf?.animeStatistics?.numDaysWatched
                                  ?.toStringAsFixed(2) ??
                              "?")
                          : (externalUser?.statistics?.manga?.daysRead
                                  ?.toStringAsFixed(2) ??
                              "?")) +
                      " Days"),
                  const SizedBox(
                    height: 5,
                  ),
                  title(category.equals("anime")
                      ? ((externalUser?.statistics?.anime?.episodesWatched
                                  ?.toString() ??
                              userProf?.animeStatistics?.numEpisodes
                                  ?.toStringAsFixed(0) ??
                              "0") +
                          " Eps")
                      : ((externalUser?.statistics?.manga?.chaptersRead
                                      ?.toString() ??
                                  "0") +
                              " Chps") +
                          " - " +
                          (externalUser?.statistics?.manga?.volumesRead
                                  ?.toString() ??
                              "0") +
                          " Vols"),
                  if (!username.equals('@me') && userId != null) ...[
                    const SizedBox(
                      height: 15,
                    ),
                    Container(
                      height: 25,
                      child: PlainButton(
                        shape: btnBorder(context),
                        onPressed: () {},
                        padding: const EdgeInsets.symmetric(horizontal: 15),
                        child: Text(S.current.Report_User),
                      ),
                    ),
                  ] else
                    SB.h5
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<int?> get _userStatusData =>
      userStatusData(category, externalUser, userProf, username.equals("@me"));

  String? get userimageUrl =>
      userProf?.picture ?? externalUser?.images?.jpg?.imageUrl;

  PreferredSizeWidget animeBodyHeader() {
    return PreferredSize(
      preferredSize: Size(double.infinity, 48),
      child: StreamBuilder<Map<String, int?>>(
          initialData: _listener.initialData,
          stream: _listener.stream,
          builder: (context, snapshot) {
            final userContentCountMap = snapshot.data;
            var statusData = _userStatusData;
            statusData = [statusData.reduce((a, b) => (a ?? 0) + (b ?? 0)), ...statusData];
            if (userContentCountMap != null) {
              // Use composite keys to get counts for current account and category
              final prefix = '${_activeListSource.name}-$category-';
              final statusMap = category == 'anime' ? allAnimeStatusMap : allMangaStatusMap;

              statusMap.keys.toList().asMap().forEach((index, status) {
                final key = '$prefix$status';
                final count = userContentCountMap[key];
                if (count != null && count > 0 && count < 300) {
                  try {
                    // index + 1 because statusData[0] is the total
                    statusData[index + 1] = count;
                  } catch (e) {
                    logDal(e);
                  }
                }
              });
            }
            final _displayValues = displayHeaders(statusData);
            return TabBar(
              controller: controller,
              isScrollable: true,
              indicatorSize: TabBarIndicatorSize.label,
              tabAlignment: TabAlignment.start,
              tabs: _displayValues
                  .map((e) => Tab(
                        text: '${e.capitalizeAll()}',
                      ))
                  .toList(),
            );
          }),
    );
  }

  Widget showInfo(String titleText, String content) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(titleText),
        const SizedBox(
          height: 5,
        ),
        Text(content, style: TextStyle(fontSize: 16)),
      ],
    );
  }

  Widget pageChangeWidget() {
    return Container(
      height: 35,
      child: ListView.builder(
        shrinkWrap: true,
        padding: EdgeInsets.symmetric(horizontal: 17, vertical: 5),
        scrollDirection: Axis.horizontal,
        itemCount: pageHeadersMap.length,
        controller: pageController,
        itemBuilder: (_, i) => HeaderButton(
            active: pageIndex == i,
            iconData: pageHeadersMap.values.elementAt(i),
            title: pageHeadersMap.keys.elementAt(i),
            onTap: () => i == collapseIndex ? scrollUp() : changePage(i)),
      ),
    );
  }

  scrollUp() {
    scrollController?.animateTo(pageHeaderSize, duration: const Duration(milliseconds: 400), curve: Curves.ease);
  }

  void jumpToContent({required ContentDetailedScreen page}) {
    navigateTo(context, page);
  }
}
