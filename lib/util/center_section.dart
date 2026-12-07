/// Index of the section that contains the vertical center of the view.
/// [boundsAt] returns null for a section that has not been built yet.
int centerSectionIndex({
  required int count,
  required double viewBottom,
  required double viewCenter,
  required ({double top, double bottom})? Function(int index) boundsAt,
}) {
  for (var i = 0; i < count; i++) {
    final bounds = boundsAt(i);
    if (bounds == null) continue;
    if (bounds.top > viewBottom) break;
    if (bounds.top <= viewCenter && bounds.bottom >= viewCenter) return i;
  }
  return 0;
}
