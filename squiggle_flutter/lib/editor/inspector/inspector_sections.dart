import 'package:squiggle_flutter/editor/inspector/inspector_section.dart';
import 'package:squiggle_flutter/editor/inspector/sections/drawing_section.dart';

/// The inspector's sections, top to bottom. It styles what is drawn next; the
/// context bar edits what is selected.
const defaultInspectorSections = <InspectorSection>[DrawingSection()];
