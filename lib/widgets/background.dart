import 'dart:io';
import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/theme/theme.dart';
import 'package:material_ui/material_ui.dart';

import 'fadingeffect.dart';

class Background extends StatelessWidget {
  final BuildContext context;
  final String? url;
  final double? height;
  final double? width;
  final bool isNetworkImage;
  final bool showLocalFile;
  final bool forceBg;
  final Color? bgColor;
  const Background({
    required this.context,
    this.url,
    this.height,
    this.showLocalFile = false,
    this.forceBg = false,
    this.bgColor,
    this.isNetworkImage = true,
    this.width = double.infinity,
  });
  /// Width to decode the image at, in whole 256 px steps so resizing the
  /// window does not decode it again for every pixel of change.
  int get _decodeWidth {
    final screen = MediaQuery.sizeOf(context);
    final boxWidth = (width != null && width!.isFinite) ? width! : screen.width;
    final boxHeight = showLocalFile ? 0.0 : (height ?? screen.height / 1.9);
    final pixels = max(boxWidth, boxHeight * 1.5) *
        MediaQuery.devicePixelRatioOf(context);
    return ((pixels / 256).ceil() * 256).clamp(256, 2048).toInt();
  }

  @override
  Widget build(BuildContext c) {
    final decodeWidth = _decodeWidth;
    return (user.pref.showBg || forceBg || showLocalFile)
        ? Stack(
            children: [
              Container(
                color: bgColor ?? Theme.of(context).scaffoldBackgroundColor,
              ),
              Container(
                width: width,
                height: showLocalFile
                    ? null
                    : (height ?? MediaQuery.of(context).size.height / 1.9),
                child: CustomPaint(
                  foregroundPainter: FadingEffect(
                    color: bgColor ?? Theme.of(context).scaffoldBackgroundColor,
                    start: 200,
                    end: 255,
                  ),
                  child: showLocalFile
                      ? Image.file(
                          File(url!),
                          fit: BoxFit.cover,
                          cacheWidth: decodeWidth,
                        )
                      : url == null || !isNetworkImage
                          ? Image.asset(
                              url ??
                                  backgroundMap[user.theme.background] ??
                                  "assets/images/fall.jpg",
                              fit: BoxFit.cover,
                              cacheWidth: decodeWidth,
                            )
                          : CachedNetworkImage(
                              imageUrl: url!,
                              fit: BoxFit.cover,
                              memCacheWidth: decodeWidth,
                            ),
                ),
              )
            ],
          )
        : Container(
            color: bgColor ?? Theme.of(context).scaffoldBackgroundColor,
          );
  }
}
