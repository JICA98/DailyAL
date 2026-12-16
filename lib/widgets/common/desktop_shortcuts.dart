import 'package:dailyanimelist/constant.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/screens/generalsearchscreen.dart';
import 'package:dailyanimelist/widgets/common/app_refresh_indicator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

void _defaultRefresh() {
  DesktopRefresh.refresh();
}

void _defaultSearch() {
  final context = MyApp.navigatorKey.currentContext;
  if (context == null) return;
  gotoPage(
    context: context,
    newPage: const GeneralSearchScreen(autoFocus: true, showBackButton: true),
  );
}

void _defaultBack() {
  MyApp.navigatorKey.currentState?.maybePop();
}

bool _isEditingText() {
  final focusContext = FocusManager.instance.primaryFocus?.context;
  return focusContext?.findAncestorWidgetOfExactType<EditableText>() != null;
}

class DesktopShortcuts extends StatelessWidget {
  final Widget child;
  final VoidCallback onRefresh;
  final VoidCallback onSearch;
  final VoidCallback onBack;

  const DesktopShortcuts({
    Key? key,
    required this.child,
    this.onRefresh = _defaultRefresh,
    this.onSearch = _defaultSearch,
    this.onBack = _defaultBack,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.f5): onRefresh,
        const SingleActivator(LogicalKeyboardKey.keyR, control: true):
            onRefresh,
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): onSearch,
        const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): onBack,
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (!_isEditingText()) onBack();
        },
      },
      child: Focus(autofocus: true, child: child),
    );
  }
}
