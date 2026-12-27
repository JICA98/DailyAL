import 'dart:async';

import 'package:dailyanimelist/constant.dart';
import 'package:dailyanimelist/extensions.dart';
import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/screens/generalsearchscreen.dart';
import 'package:dailyanimelist/user/hompagepref.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

class CFutureBuilder<T> extends StatelessWidget {
  final Function(AsyncSnapshot<T>) done;
  final Widget loadingChild;
  final Future<T>? future;
  final ValueChanged<Object?>? onError;
  final VoidCallback? onRetry;
  const CFutureBuilder({
    Key? key,
    required this.future,
    required this.done,
    required this.loadingChild,
    this.onError,
    this.onRetry,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
        future: future,
        builder: (_, snapshot) {
          if (snapshot.hasError) {
            if (onError != null) {
              onError!(snapshot.error);
              return done(AsyncSnapshot.nothing());
            }
            return _FutureError(onRetry: onRetry);
          }
          if (snapshot.hasData &&
              snapshot.connectionState == ConnectionState.done) {
            return done(snapshot);
          } else {
            return loadingChild;
          }
        });
  }
}

class _FutureError extends StatelessWidget {
  final VoidCallback? onRetry;
  const _FutureError({this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 20),
          Text(
            S.current.Error_Loading_Content,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: Text(S.current.refresh),
            ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class StateFullFutureWidget<T> extends StatefulWidget {
  final Widget Function(AsyncSnapshot<T>) done;
  final Widget loadingChild;
  final ValueChanged<Object?>? onError;
  final Future<T> Function() future;
  final String? refKey;
  const StateFullFutureWidget({
    Key? key,
    required this.done,
    required this.loadingChild,
    required this.future,
    this.refKey,
    this.onError,
  }) : super(key: key);

  @override
  State<StateFullFutureWidget<T>> createState() =>
      _StateFullFutureWidgetState<T>();
}

class _StateFullFutureWidgetState<T> extends State<StateFullFutureWidget<T>>
    with AutomaticKeepAliveClientMixin {
  late Future<T> future;

  @override
  void initState() {
    super.initState();
    future = widget.future();
  }

  @override
  void didUpdateWidget(covariant StateFullFutureWidget<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (mounted &&
        oldWidget.refKey != null &&
        widget.refKey != null &&
        !oldWidget.refKey!.equals(widget.refKey)) {
      setState(() {
        future = widget.future();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CFutureBuilder(
      future: future,
      done: widget.done,
      loadingChild: widget.loadingChild,
      onError: widget.onError,
      onRetry: () {
        if (mounted) {
          setState(() {
            future = widget.future();
          });
        }
      },
    );
  }

  @override
  bool get wantKeepAlive => true;
}

class PageItem<T> {
  final List<T> rowItems;
  PageItem(this.rowItems);
}

class InfinitePagination<T> extends StatefulWidget {
  final Future<List<T>> Function(int pageIndex) future;
  final Widget Function(BuildContext _, PageItem<T> item, int index)
      itemBuilder;
  final String? refKey;
  final int pageSize;
  final int initialIndex;
  final DisplayType displayType;
  final int gridChildCount;
  final ScrollController? scrollController;
  final bool enableCustomFilter;
  final List<T> Function(List<List<T>> items)? customFilterBuilder;
  final String? customFilterKey;
  final bool loadAllPages;
  final ValueChanged<int>? countChange;

  const InfinitePagination({
    Key? key,
    required this.future,
    required this.pageSize,
    this.refKey,
    this.initialIndex = 0,
    required this.itemBuilder,
    this.gridChildCount = 2,
    this.scrollController,
    this.displayType = DisplayType.list_vert,
    this.enableCustomFilter = false,
    this.customFilterBuilder,
    this.countChange,
    this.customFilterKey,
    this.loadAllPages = false,
  }) : super(key: key);

  @override
  State<InfinitePagination<T>> createState() => _InfinitePaginationState<T>();
}

class _InfinitePaginationState<T> extends State<InfinitePagination<T>> {
  int _pageSize = 20;
  ScrollController? _scrollController;
  late final PagingController<int, List<T>> _pagingController;

  /// Page keys are offsets: the next page starts after the items loaded so
  /// far. A page shorter than [_pageSize] is the last one.
  int _nextOffset = 0;
  bool _reachedEnd = false;
  int _refreshCount = 0;

  @override
  void initState() {
    super.initState();
    _pageSize = widget.pageSize;
    _scrollController = widget.scrollController;
    _pagingController = PagingController<int, List<T>>(
      getNextPageKey: (_) => _reachedEnd ? null : _nextOffset,
      fetchPage: _fetchPage,
    )..addListener(_onPagingChanged);
  }

  @override
  void dispose() {
    _pagingController.removeListener(_onPagingChanged);
    _pagingController.dispose();
    super.dispose();
  }

  Future<List<List<T>>> _fetchPage(int offset) async {
    final refreshCount = _refreshCount;
    final List<T> newItems;
    try {
      newItems = await widget.future(offset);
    } on Exception {
      rethrow;
    } catch (error) {
      // The controller keeps an Exception as the page error and rethrows
      // anything else; a failed page shows the error indicator instead.
      throw Exception(error);
    }
    if (refreshCount != _refreshCount) return [];
    _nextOffset = offset + newItems.length;
    _reachedEnd = newItems.length < _pageSize;
    return transformItems(newItems);
  }

  /// Rebuilds once a fetch has finished, so the custom filter and the count
  /// see the new items.
  void _onPagingChanged() {
    if (!mounted || _pagingController.value.isLoading) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      // Changed while a frame is being built (a reset from didUpdateWidget):
      // the widget rebuilds in this frame anyway.
      WidgetsBinding.instance.addPostFrameCallback((_) => _afterPageChange());
    } else {
      _afterPageChange();
    }
  }

  void _afterPageChange() {
    if (!mounted) return;
    setState(() {});
    _sendCount();
    _loadRemainingPages();
  }

  bool get _isLoadingRemainingPages =>
      widget.loadAllPages &&
      !_reachedEnd &&
      _pagingController.value.error == null;

  void _loadRemainingPages() {
    if (!_isLoadingRemainingPages) return;
    scheduleMicrotask(() {
      if (mounted && _isLoadingRemainingPages) {
        _pagingController.fetchNextPage();
      }
    });
  }

  void _sendCount() {
    widget.countChange
        ?.call(_pagingController.value.items.expand((e) => e).length);
  }

  List<List<T>> transformItems(List<T> items) {
    if (widget.displayType == DisplayType.list_vert) {
      return items.map((e) => [e]).toList();
    } else {
      return items.chunked(widget.gridChildCount).toList();
    }
  }

  @override
  void didUpdateWidget(covariant InfinitePagination<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_hasKeyChanged(oldWidget.refKey, widget.refKey)) {
      _refreshCount++;
      _nextOffset = 0;
      _reachedEnd = false;
      _pagingController.refresh();
      _loadRemainingPages();
      return;
    }
    if (widget.loadAllPages && !oldWidget.loadAllPages) {
      _loadRemainingPages();
    }
    if (oldWidget.displayType != widget.displayType ||
        oldWidget.gridChildCount != widget.gridChildCount) {
      final state = _pagingController.value;
      if (state.keys.isNotEmpty) {
        // Re-chunk everything loaded so far into one page; the page keys
        // are offsets kept in this state, so one key is enough.
        _pagingController.value = state.copyWith(
          pages: [transformItems(state.items.expand((e) => e).toList())],
          keys: [state.keys.last],
        );
      }
    }
  }

  Widget? _remainingPagesStatus() {
    if (_isLoadingRemainingPages) return loadingCenterColored;
    if (widget.loadAllPages && _pagingController.value.error != null) {
      return Center(
        child: IconButton(
          key: const ValueKey('retry_remaining_pages'),
          tooltip: S.current.Couldnt_connect_network,
          onPressed: () {
            _pagingController.fetchNextPage();
            setState(() {});
          },
          icon: const Icon(Icons.refresh),
        ),
      );
    }
    return null;
  }

  bool _hasKeyChanged(String? oldKey, String? newKey) {
    return oldKey != null && newKey != null && !oldKey.equals(newKey);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.customFilterBuilder != null && widget.enableCustomFilter) {
      final filtered = transformItems(
          widget.customFilterBuilder!(_pagingController.value.items));
      final status = _remainingPagesStatus();
      if (filtered.expand((e) => e).isEmpty)
        return SizedBox.expand(child: status ?? showNoContent());
      return ListView.builder(
        itemCount: filtered.length + (status == null ? 0 : 1),
        controller: _scrollController,
        itemBuilder: (_, index) => index == filtered.length
            ? Padding(padding: const EdgeInsets.all(20), child: status)
            : widget.itemBuilder(_, PageItem(filtered[index]), index),
      );
    }
    return PagingListener<int, List<T>>(
      controller: _pagingController,
      builder: (context, state, fetchNextPage) => PagedListView<int, List<T>>(
        state: state,
        fetchNextPage: fetchNextPage,
        scrollController: _scrollController,
        builderDelegate: PagedChildBuilderDelegate<List<T>>(
          firstPageErrorIndicatorBuilder: (_, __) => showErrorImage(),
          noItemsFoundIndicatorBuilder: (_) => showNoContent(),
          noMoreItemsIndicatorBuilder: (_) =>
              showNoContent(text: S.current.NoMoreItemsFound),
          itemBuilder: (_, item, index) =>
              widget.itemBuilder(_, PageItem(item), index),
        ),
      ),
    );
  }
}
