import 'dart:ui';

import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/label_layout.dart';

mixin LabelCapable {
  String get label;
  set label(String value);

  void setLabel(Feature feature, String value) => label = value;

  /// The color the label is drawn in on a canvas of this [brightness].
  Color labelColor(Brightness brightness);

  /// Where and how the label is typeset; drives painting and inline editing.
  LabelLayout labelLayout(Feature feature);
}
