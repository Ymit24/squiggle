import 'package:squiggle_flutter/editor/inspector/inspector_section.dart';
import 'package:squiggle_flutter/editor/inspector/sections/arrange_section.dart';
import 'package:squiggle_flutter/editor/inspector/sections/auto_layout_section.dart';
import 'package:squiggle_flutter/editor/inspector/sections/drawing_section.dart';
import 'package:squiggle_flutter/editor/inspector/sections/group_path_section.dart';
import 'package:squiggle_flutter/editor/inspector/sections/group_section.dart';
import 'package:squiggle_flutter/editor/inspector/sections/style_section.dart';

/// The inspector's sections, top to bottom.
const defaultInspectorSections = <InspectorSection>[
  GroupPathSection(),
  GroupSection(),
  AutoLayoutSection(),
  DrawingSection(),
  StyleSection(),
  ArrangeSection(),
];
