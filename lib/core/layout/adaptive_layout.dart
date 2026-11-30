import 'package:flutter/widgets.dart';

// Material 3's expanded window class starts at 840 dp, the narrowest width
// where a list and a detail pane are both readable.
const double kTwoPaneMinWidth = 840;

/// Whether list and detail panes fit side by side on this screen.
bool useTwoPanes(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= kTwoPaneMinWidth;
