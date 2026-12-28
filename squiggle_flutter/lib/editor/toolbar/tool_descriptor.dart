import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/tools/create_feature_tool.dart';
import 'package:squiggle_flutter/tools/create_line_tool.dart';
import 'package:squiggle_flutter/tools/create_text_tool.dart';
import 'package:squiggle_flutter/tools/pan_tool.dart';
import 'package:squiggle_flutter/tools/select_tool/select_tool.dart';
import 'package:squiggle_flutter/tools/tool.dart';

/// A tool the user can pick, as the toolbar and keyboard shortcuts present it.
class ToolDescriptor {
  const ToolDescriptor({
    required this.name,
    this.icon,
    this.iconAsset,
    this.glyph,
    required this.keys,
    required this.create,
    required this.matches,
  });

  final String name;

  /// How the toolbar draws the tool; exactly one is set.
  final IconData? icon;
  final String? iconAsset;
  final String? glyph;

  /// Keys that pick the tool. The last one is shown on its button.
  final List<LogicalKeyboardKey> keys;

  final Tool Function() create;

  /// Whether [tool] is the one this describes.
  final bool Function(Tool tool) matches;

  List<String> get keyLabels => [for (final key in keys) key.keyLabel];
}

/// Every tool, in toolbar order.
final toolDescriptors = [
  ToolDescriptor(
    name: 'Pan',
    icon: LucideIcons.hand,
    keys: const [LogicalKeyboardKey.keyH],
    create: PanTool.new,
    matches: (tool) => tool is PanTool,
  ),
  ToolDescriptor(
    name: 'Select',
    iconAsset: 'assets/icons/arrow_selector_tool.svg',
    keys: const [LogicalKeyboardKey.keyV, LogicalKeyboardKey.digit1],
    create: SelectTool.new,
    matches: (tool) => tool is SelectTool,
  ),
  ToolDescriptor(
    name: 'Rectangle',
    iconAsset: 'assets/icons/crop_square.svg',
    keys: const [LogicalKeyboardKey.keyR, LogicalKeyboardKey.digit2],
    create: CreateFeatureTool.rect,
    matches: (tool) =>
        tool is CreateFeatureTool && tool.kind is FeatureKindRectangle,
  ),
  ToolDescriptor(
    name: 'Ellipse',
    iconAsset: 'assets/icons/circle.svg',
    keys: const [LogicalKeyboardKey.keyC, LogicalKeyboardKey.digit3],
    create: CreateFeatureTool.circle,
    matches: (tool) =>
        tool is CreateFeatureTool && tool.kind is FeatureKindCircle,
  ),
  ToolDescriptor(
    name: 'Line',
    iconAsset: 'assets/icons/line.svg',
    keys: const [LogicalKeyboardKey.keyL, LogicalKeyboardKey.digit4],
    create: CreateLineTool.new,
    matches: (tool) => tool is CreateLineTool,
  ),
  ToolDescriptor(
    name: 'Text',
    glyph: 'A',
    keys: const [LogicalKeyboardKey.keyT, LogicalKeyboardKey.digit5],
    create: CreateTextTool.new,
    matches: (tool) => tool is CreateTextTool,
  ),
];
