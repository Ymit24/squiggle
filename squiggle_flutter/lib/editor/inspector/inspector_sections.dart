import 'package:squiggle_flutter/editor/inspector/inspector_section.dart';
import 'package:squiggle_flutter/editor/inspector/sections/arrange_section.dart';
import 'package:squiggle_flutter/editor/inspector/sections/drawing_section.dart';
import 'package:squiggle_flutter/editor/inspector/sections/style_section.dart';

/// The inspector's sections, top to bottom.
const defaultInspectorSections = <InspectorSection>[
  DrawingSection(),
  StyleSection(),
  ArrangeSection(),
];
