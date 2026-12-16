import 'package:dailyanimelist/widgets/avatarwidget.dart';
import 'package:dailyanimelist/widgets/customfuture.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:material_ui/material_ui.dart';

class RailProfileIcon extends StatelessWidget {
  final Future<UserProf?> future;
  final VoidCallback onTap;
  final bool isSelected;

  const RailProfileIcon({
    super.key,
    required this.future,
    required this.onTap,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    return CFutureBuilder<UserProf?>(
      loadingChild: const SizedBox.shrink(),
      future: future,
      onError: (_) {},
      done: (userProf) {
        return Material(
          color: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
            child: Container(
              height: 45,
              width: 45,
              decoration: BoxDecoration(
                border: isSelected
                    ? Border.all(
                        color: Theme.of(context).colorScheme.primary,
                        width: 2.0)
                    : null,
                borderRadius: BorderRadius.circular(22.5),
              ),
              child: AvatarWidget(
                url: userProf.data?.picture,
                onTap: onTap,
              ),
            ),
          ),
        );
      },
    );
  }
}
