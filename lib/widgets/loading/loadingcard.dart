import 'dart:math';

import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/widgets/shimmecolor.dart';
import 'package:material_ui/material_ui.dart';

Widget loadingCardList({
  double? containerHeight,
  double height = 150.0,
  double width = 100.0,
  Axis axis = Axis.horizontal,
  int itemCount = 6,
  EdgeInsetsGeometry listPadding = EdgeInsets.zero,
}) {
  return ShimmerColor(
    Container(
      height: containerHeight,
      child: ListView.builder(
        scrollDirection: axis,
        itemCount: itemCount,
        padding: listPadding,
        itemBuilder: (context, index) => LoadingCard(
          height: height,
          width: width,
        ),
      ),
    ),
  );
}

class LoadingCard extends StatelessWidget {
  final double height;
  final double width;
  const LoadingCard({this.height = 150.0, this.width = 100.0});
  @override
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 5),
      child: LayoutBuilder(builder: (context, constraints) {
        final room = constraints.hasBoundedHeight
            ? max(0.0, constraints.maxHeight - _gap)
            : double.infinity;
        return Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              height: min(this.height, room),
              child: Container(
                width: this.width,
                child: Material(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            SizedBox(height: _gap),
            Container(width: this.width),
          ],
        );
      }),
    );
  }
}
