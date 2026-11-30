import 'package:flutter/widgets.dart';

// Material 3's expanded window class starts at 840 dp, the narrowest width
// where a list and a detail pane are both readable.
const double kTwoPaneMinWidth = 840;

// Phones stay below 600 dp on their short side, so large phones in
// landscape keep the single-pane layout.
const double kTabletMinShortestSide = 600;

/// Whether list and detail panes fit side by side on this tablet screen.
bool useTwoPanes(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.shortestSide >= kTabletMinShortestSide &&
      size.width >= kTwoPaneMinWidth;
}
