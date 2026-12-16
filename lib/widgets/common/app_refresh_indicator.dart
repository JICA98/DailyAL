import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:visibility_detector/visibility_detector.dart';

class DesktopRefresh {
  DesktopRefresh._();

  static final Map<Object, Future<void> Function()> _visible = {};

  static void setVisible(
    Object owner,
    bool visible,
    Future<void> Function() onRefresh,
  ) {
    if (visible) {
      _visible
        ..remove(owner)
        ..[owner] = onRefresh;
    } else {
      _visible.remove(owner);
    }
  }

  static bool refresh() {
    if (_visible.isEmpty) return false;
    _visible.values.last();
    return true;
  }
}

class AppRefreshIndicator extends StatefulWidget {
  final Future<void> Function() onRefresh;
  final Widget child;

  const AppRefreshIndicator({
    Key? key,
    required this.onRefresh,
    required this.child,
  }) : super(key: key);

  static bool get usesPullGesture => switch (defaultTargetPlatform) {
        TargetPlatform.android ||
        TargetPlatform.iOS ||
        TargetPlatform.fuchsia =>
          true,
        _ => false,
      };

  @override
  State<AppRefreshIndicator> createState() => _AppRefreshIndicatorState();
}

class _AppRefreshIndicatorState extends State<AppRefreshIndicator> {
  @override
  void dispose() {
    DesktopRefresh.setVisible(this, false, widget.onRefresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AppRefreshIndicator.usesPullGesture) {
      return RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: widget.child,
      );
    }
    return VisibilityDetector(
      key: ObjectKey(this),
      onVisibilityChanged: (info) => DesktopRefresh.setVisible(
        this,
        info.visibleFraction > 0,
        () => widget.onRefresh(),
      ),
      child: widget.child,
    );
  }
}
