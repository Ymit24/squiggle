import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/line_end_cap_selector.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';
import 'package:squiggle_flutter/models/style_value_serialization.dart';

class InspectorEndCapField extends InspectorField<LineEndCap> {
  InspectorEndCapField({
    required super.fieldKey,
    required super.label,
    required this.isStart,
    required LineEndCap value,
    required ValueChanged<LineEndCap> onEndCapChanged,
  }) : super(
         group: InspectorGroup.ends,
         values: [value],
         callbacks: [onEndCapChanged],
       );

  final bool isStart;

  @override
  bool get isHalfWidth => true;

  @override
  Object? encodeValue(LineEndCap value) => value.name;

  @override
  LineEndCap decodeValue(Object? raw) =>
      decodeStyleEnum(raw, LineEndCap.values);
  @override
  Widget build(BuildContext context, void Function(LineEndCap) onUpdate) =>
      LineEndCapSelector(
        activeEndCap: activeValue,
        isMixed: isMixed,
        isStart: isStart,
        onEndCapSelected: onUpdate,
      );
}
