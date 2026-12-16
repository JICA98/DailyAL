import 'dart:math';

import 'package:flutter/widgets.dart';

/// Width to decode a network image at so it is not decoded far larger than it
/// is shown. Rounded up in 64 px steps so small layout changes do not decode
/// the image again. Returns null when the shown size is unknown.
///
/// Covers are roughly 0.7 as wide as they are tall, so a tall, narrow box needs
/// at least `height * 0.8` pixels of width to stay sharp with `BoxFit.cover`.
int? decodeWidthFor(BuildContext context, {double? width, double? height}) {
  final fromWidth = (width != null && width.isFinite) ? width : 0.0;
  final fromHeight = (height != null && height.isFinite) ? height * 0.8 : 0.0;
  final logical = max(fromWidth, fromHeight);
  if (logical <= 0) return null;
  final pixels = logical * MediaQuery.devicePixelRatioOf(context);
  return ((pixels / 64).ceil() * 64).clamp(64, 2048).toInt();
}

/// For decorative backgrounds that are faint (about 10% opacity).
const int decorativeDecodeWidth = 400;

/// The app logo is 512 px square but is shown at 35 to 96 px.
const ImageProvider appLogoImage =
    ResizeImage(AssetImage('assets/images/dal-black-bg.png'), width: 192);

/// For bundled fallback pictures when the shown size is not known.
const int fallbackDecodeWidth = 384;
