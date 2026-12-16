import 'package:dailyanimelist/widgets/common/app_refresh_indicator.dart';
import 'dart:async';

import 'package:dailyanimelist/api/auth/auth.dart';
import 'package:dailyanimelist/api/malapi.dart';
import 'package:dailyanimelist/constant.dart';
import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/pages/home/newswidget.dart';
import 'package:dailyanimelist/pages/search/all_genre_widget.dart';
import 'package:dailyanimelist/pages/search/allrankingwidget.dart';
import 'package:dailyanimelist/screens/generalsearchscreen.dart';
import 'package:dailyanimelist/user/hompagepref.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/util/homepageutils.dart';
import 'package:dailyanimelist/util/responsive_helper.dart';
import 'package:dailyanimelist/widgets/custombutton.dart';
import 'package:dailyanimelist/widgets/forum/forumtopicwidget.dart';
import 'package:dailyanimelist/widgets/homeappbar.dart';
import 'package:dailyanimelist/widgets/loading/loadingcard.dart';
import 'package:dailyanimelist/widgets/shimmecolor.dart';
import 'package:dailyanimelist/widgets/slivers.dart';
import 'package:dailyanimelist/widgets/user/contentlistwidget.dart';
import 'package:dal_commons/commons.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    Key? key,
  }) : super(key: key);

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool hasOpened = false;
  double height = 50;
  ScrollController scrollController = new ScrollController();
  ScrollController bodyHeaderController = new ScrollController();
  bool transition = false;
  var topHeaders = <String, dynamic>{};
  late String refKey;

  @override
  void initState() {
    super.initState();
    setRefKey();
    hasOpened = false;
    startOpeningAnimation();
    checkIfMalUnderMaintenance();

    Future.delayed(Duration.zero).then((value) {
      initLangs();
      if (mounted) user.addListener(_userListener);
    });
  }

  void _userListener() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    user.removeListener(_userListener);
    scrollController.dispose();
    bodyHeaderController.dispose();
    super.dispose();
  }

  void setRefKey() {
    refKey = MalAuth.codeChallenge(12);
  }

  void checkIfMalUnderMaintenance() async {
    final isUnderMaintenance = await MalApi.isUnderMaintenance();
    if (isUnderMaintenance) {
      showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
                title: Text(S.current.Mal_Under_Maintenance),
                content: Text(S.current.Mal_Under_Maintenance_Desc),
                actions: [
                  CupertinoDialogAction(
                    child: Text(S.current.Ok),
                    onPressed: () {
                      Navigator.pop(context);
                    },
                  )
                ],
              ));
    }
  }

  startOpeningAnimation() async {
    Future.delayed(Duration.zero).then((value) {
      if (mounted) {
        setState(() {
          hasOpened = true;
          height = 0;
        });
      }
    });
  }

  initLangs() {
    topHeaders = {
      S.of(context).Categories: AllRankingWidget(
        category: 'anime',
        fullScreen: true,
      ),
      S.of(context).Genres: _showGenresModal,
      S.of(context).top_anime: GeneralSearchScreen(
        searchQuery: "#all",
        autoFocus: false,
        showBackButton: true,
      ),
      S.of(context).top_mange: GeneralSearchScreen(
        searchQuery: "#all@manga",
        autoFocus: false,
        showBackButton: true,
      ),
      S.of(context).top_airing: GeneralSearchScreen(
        searchQuery: "#airing",
        autoFocus: false,
        showBackButton: true,
      ),
      S.of(context).popular_anime: GeneralSearchScreen(
        searchQuery: "#bypopularity",
        autoFocus: false,
        showBackButton: true,
      ),
      S.of(context).popular_manga: GeneralSearchScreen(
        searchQuery: "#bypopularity@manga",
        autoFocus: false,
        showBackButton: true,
      )
    };
  }

  _showGenresModal() => showBottomSheet(
      context: context,
      builder: (_) => Material(
            child: SizedBox(
              height: 260.0,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(S.of(context).Genres),
                        IconButton(
                          icon: Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        )
                      ],
                    ),
                  ),
                  AllGenreWidget(
                    category: 'anime',
                  ),
                ],
              ),
            ),
          ));

  @override
  Widget build(BuildContext context) {
    // Use isExpandedOrLarger for consistency with homescreen navigation
    final isTablet = ResponsiveHelper.isExpandedOrLarger(context);

    return Padding(
      padding: EdgeInsets.only(left: 0, right: 0, top: 0),
      child: AnimatedOpacity(
        opacity: hasOpened ? 1 : 0,
        duration: Duration(milliseconds: 500),
        child: DefaultTabController(
          length: topHeaders.length,
          child: NestedScrollView(
            controller: scrollController,
            headerSliverBuilder: (_, __) => [_buildAppBar(isTablet)],
            body: AppRefreshIndicator(
              onRefresh: () async {
                setRefKey();
                if (mounted) setState(() {});
              },
              child: CustomScrollWrapper(newSlivers(isTablet)),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> newSlivers(bool isTablet) {
    if (isTablet) {
      return [
        SliverPadding(
          padding: ResponsiveHelper.getContentPadding(context),
          sliver: contentSliverBuilder(),
        ),
        SliverToBoxAdapter(child: SB.h80)
      ];
    }
    return [contentSliverBuilder(), SliverToBoxAdapter(child: SB.h80)];
  }

  SliverLayoutBuilder _buildAppBar([bool isTablet = false]) {
    return SliverLayoutBuilder(
      builder: (p0, c) => SliverAppBar(
        automaticallyImplyLeading: false,
        pinned: true,
        floating: true,
        title: isTablet
            ? SB.z
            : Padding(
                padding: EdgeInsets.only(bottom: 5.0),
                child: AppBarHome(
                  onUiChange: () {
                    if (mounted) setState(() {});
                  },
                ),
              ),
        actions: <Widget>[SB.z],
        titleSpacing: 0.0,
        backgroundColor: c.scrollOffset > 0 ? null : Colors.transparent,
        toolbarHeight: kToolbarHeight,
        bottom: _buildTopHeader(c, isTablet),
      ),
    );
  }

  PreferredSize _buildTopHeader(SliverConstraints c, [bool isTablet = false]) {
    return PreferredSize(
      preferredSize: Size(double.infinity, 52),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: 10,
          top: 7.0,
          left: isTablet ? ResponsiveHelper.getHorizontalPadding(context) : 0,
          right: isTablet ? ResponsiveHelper.getHorizontalPadding(context) : 0,
        ),
        child: Container(
          height: 35,
          child: Center(
            child: ListView(
              shrinkWrap: true,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: topHeaders.keys
                  .map((key) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: ShadowButton(
                          elevation: 0.0,
                          child: Text(
                            key,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          onPressed: () {
                            var value = topHeaders[key]!;
                            if (value is Widget) {
                              gotoPage(context: context, newPage: value);
                            } else if (value is Function) {
                              value();
                            }
                          },
                          backgroundColor: Color(c.scrollOffset > 0
                                  ? Theme.of(context).cardColor.value
                                  : Theme.of(context).cardColor.value)
                              .withOpacity(c.scrollOffset > 0 ? 0.1 : 0.4),
                          padding: const EdgeInsets.symmetric(horizontal: 15),
                        ),
                      ))
                  .toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget contentSliverBuilder() {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (_, index) => ContentHomeWidget(
          refKey: refKey,
          apiPref: user.pref.hpApiPrefList.elementAt(index),
        ),
        childCount: user.pref.hpApiPrefList.length,
      ),
    );
  }
}

class ContentHomeWidget extends StatefulWidget {
  final HomePageApiPref apiPref;
  final String refKey;
  ContentHomeWidget({required this.apiPref, required this.refKey});
  @override
  _ContentHomeWidgetState createState() => _ContentHomeWidgetState();
}

class _ContentHomeWidgetState extends State<ContentHomeWidget>
    with AutomaticKeepAliveClientMixin {
  dynamic content;
  bool _failed = false;
  late HomePageApiPref apiPref;

  @override
  void initState() {
    super.initState();
    apiPref = widget.apiPref;
    getData();
  }

  @override
  void didUpdateWidget(covariant ContentHomeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    bool forceUpdate = (!oldWidget.refKey.equals(widget.refKey));
    if ((widget.apiPref != apiPref && mounted) || forceUpdate) {
      setState(() {
        content = null;
        _failed = false;
        apiPref = widget.apiPref;
        getData(forceUpdate);
      });
    }
  }

  void getData([bool forceUpdate = false]) async {
    try {
      final result = await HomePageUtils().getFuture(apiPref, forceUpdate);
      content = result;
      if (mounted) setState(() => _failed = _hasNoData(result));
    } catch (e) {
      logDal(e);
      if (mounted) setState(() => _failed = true);
    }
  }

  /// A failed request comes back as null or as a result without any data.
  bool _hasNoData(dynamic result) {
    if (result == null) return true;
    try {
      return result.data == null;
    } catch (_) {
      return false;
    }
  }

  void _retry() {
    setState(() {
      _failed = false;
      content = null;
    });
    getData(true);
  }

  Widget get _failedWidget {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(S.current.Error_Loading_Content, textAlign: TextAlign.center),
          TextButton(onPressed: _retry, child: Text(S.current.refresh)),
        ],
      ),
    );
  }

  @override
  // ignore: must_call_super
  Widget build(BuildContext context) {
    if (!apiPref.value.authOnly || user.status == AuthStatus.AUTHENTICATED) {
      if (_failed) return _failedWidget;
      if (content == null) {
        return _loadingWidget;
      } else {
        return _doneWidget;
      }
    } else
      return SB.z;
  }

  Widget get _doneWidget {
    switch (apiPref.contentType) {
      case HomePageType.top_manga:
        return _columnWidget;
      case HomePageType.forum:
        return _forumTopics;
      case HomePageType.user_list:
        return _columnWidget;
      case HomePageType.news:
        return content is FeaturedResult ? _buildNewsWidget : _loadingWidget;
      default:
    }
    return _columnWidget;
  }

  Widget get _forumTopics {
    final isTablet = ResponsiveHelper.isTabletOrLarger(context);
    final horizontalPadding = isTablet ? 0.0 : 15.0;

    return Column(
      children: [
        SB.h20,
        Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: HomePageTitleWidget(content, apiPref),
        ),
        ForumTopicsList(
          topics: content?.data,
          shimmerItemCount: 3,
          padding: EdgeInsets.zero,
          showMax: 6,
        )
      ],
    );
  }

  Widget get _buildNewsWidget {
    final isTablet = ResponsiveHelper.isTabletOrLarger(context);
    final horizontalPadding = isTablet ? 0.0 : 15.0;

    return Column(
      children: [
        SB.h10,
        Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: HomePageTitleWidget(content, apiPref),
        ),
        SB.h5,
        if (content?.data == null || content.data.isEmpty)
          HomePageNewsWidget(List.generate(6, (index) => FeaturedBaseNode()))
        else
          HomePageNewsWidget(content?.data)
      ],
    );
  }

  Widget get _columnWidget {
    String category =
        apiPref.contentType == HomePageType.top_manga ? 'manga' : 'anime';
    if (apiPref.value.userCategory != null) {
      category = apiPref.value.userCategory!;
    }
    final tile = tileMap.tryAt(user.pref.homePageTileSize)!;
    var height = tile.containerHeight;
    var width = height * (2 / 3);
    final isTablet = ResponsiveHelper.isTabletOrLarger(context);
    final horizontalPadding = isTablet ? 0.0 : 15.0;

    return Column(children: [
      SB.h15,
      Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        child: HomePageTitleWidget(content, apiPref),
      ),
      SB.h15,
      (content?.data != null && content.data.isNotEmpty)
          ? horizontalList(
              category: category,
              items: content.data,
            )
          : ShimmerColor(
              Container(
                height: height,
                child: ListView.builder(
                  padding: EdgeInsets.only(
                      left: horizontalPadding, right: horizontalPadding),
                  itemCount: 10,
                  scrollDirection: Axis.horizontal,
                  itemBuilder: (context, index) => LoadingCard(
                    height: height,
                    width: width,
                  ),
                ),
              ),
            ),
    ]);
  }

  Widget get _loadingWidget {
    switch (apiPref.contentType) {
      case HomePageType.forum:
        return _forumTopics;
      case HomePageType.news:
        return _buildNewsWidget;
      default:
    }
    return _columnWidget;
  }

  @override
  bool get wantKeepAlive => true;
}

class HomePageTitleWidget extends StatelessWidget {
  final content;
  final HomePageApiPref apiPref;
  const HomePageTitleWidget(this.content, this.apiPref, {Key? key})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    String _title = apiPref.value.title;
    _title = HomePageUtils().titleBuilder(apiPref, context, true);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            _title,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        IconButton(
          icon: Icon(Icons.arrow_forward),
          onPressed: (content?.data != null && content.data.isNotEmpty)
              ? () {
                  if ((content?.data != null && content.data.isNotEmpty))
                    gotoPage(
                        context: context,
                        newPage: HomePageUtils().viewAllBuilder(apiPref));
                }
              : null,
        ),
      ],
    );
  }
}
