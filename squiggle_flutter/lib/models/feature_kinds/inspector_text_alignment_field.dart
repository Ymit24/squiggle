import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/text_horizontal_alignment_selector.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/text_vertical_alignment_selector.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';
import 'package:squiggle_flutter/models/style_value_serialization.dart';

class InspectorVerticalTextAlignmentField
    extends InspectorField<TextVerticalAlignment> {
  InspectorVerticalTextAlignmentField({
    required super.fieldKey,
    required super.label,
    required TextVerticalAlignment value,
    required ValueChanged<TextVerticalAlignment> onTextAlignChanged,
  }) : super(
         group: InspectorGroup.text,
         values: [value],
         callbacks: [onTextAlignChanged],
       );

  @override
  bool get isHalfWidth => true;

  @override
  Object? encodeValue(TextVerticalAlignment value) => value.name;

  @override
  TextVerticalAlignment decodeValue(Object? raw) =>
      decodeStyleEnum(raw, TextVerticalAlignment.values);
  @override
  Widget build(
    BuildContext context,
    void Function(TextVerticalAlignment) onUpdate,
  ) => TextVerticalAlignmentSelector(
    activeAlignment: activeValue,
    isMixed: isMixed,
    onAlignmentSelected: onUpdate,
  );
}

class InspectorHorizontalTextAlignmentField
    extends InspectorField<TextHorizontalAlignment> {
  InspectorHorizontalTextAlignmentField({
    required super.fieldKey,
    required super.label,
    required TextHorizontalAlignment value,
    required ValueChanged<TextHorizontalAlignment> onTextAlignChanged,
  }) : super(
         group: InspectorGroup.text,
         values: [value],
         callbacks: [onTextAlignChanged],
       );

  @override
  bool get isHalfWidth => true;

  @override
  Object? encodeValue(TextHorizontalAlignment value) => value.name;

  @override
  TextHorizontalAlignment decodeValue(Object? raw) =>
      decodeStyleEnum(raw, TextHorizontalAlignment.values);
  @override
  Widget build(
    BuildContext context,
    void Function(TextHorizontalAlignment) onUpdate,
  ) => TextHorizontalAlignmentSelector(
    activeAlignment: activeValue,
    isMixed: isMixed,
    onAlignmentSelected: onUpdate,
  );
}
