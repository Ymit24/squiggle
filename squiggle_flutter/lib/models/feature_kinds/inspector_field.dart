import 'package:flutter/material.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/feature_kinds/inspector_group.dart';

export 'inspector_color_field.dart';
export 'inspector_end_cap_field.dart';
export 'inspector_fill_type_field.dart';
export 'inspector_group.dart';
export 'inspector_numeric_field.dart';
export 'inspector_opacity_field.dart';
export 'inspector_stroke_type_field.dart';
export 'inspector_text_alignment_field.dart';

abstract class InspectorField<T> {
  InspectorField({
    required this.fieldKey,
    required this.label,
    required this.group,
    required this.values,
    required this.callbacks,
  });

  String fieldKey;
  String label;
  InspectorGroup group;

  List<T> values;
  List<Function(T)> callbacks;

  T get activeValue => values.first;

  bool get isMixed => values.toSet().length > 1;

  /// Whether the control is narrow enough to share its row with another.
  bool get isHalfWidth => false;

  static Map<String, InspectorField> byKeyForFeatures(List<Feature> features) {
    final inspectorFieldByKey = <String, InspectorField>{};
    for (final field in features.expand(
      (feature) => feature.kind.buildInspectorFields(feature: feature),
    )) {
      final fieldKey = field.fieldKey;
      if (inspectorFieldByKey.containsKey(fieldKey)) {
        inspectorFieldByKey[fieldKey]!.merge(field);
      } else {
        inspectorFieldByKey[fieldKey] = field;
      }
    }
    return inspectorFieldByKey;
  }

  void merge(InspectorField<T> other) {
    values.addAll(other.values);
    callbacks.addAll(other.callbacks);
    // A color shared by a shape and a text is listed once, as a stroke.
    if (other.group.index < group.index) group = other.group;
  }

  /// Builds the control alone; whoever places it adds the group's name.
  Widget build(BuildContext context, void Function(T) onUpdate);

  void apply(T value) {
    for (final callback in callbacks) {
      callback(value);
    }
  }

  Object? encodeValue(T value);
  T decodeValue(Object? raw);

  /// Invalid overrides leave the current default intact.
  void applySerialized(Object? raw) {
    final T value;
    try {
      value = decodeValue(raw);
    } on FormatException {
      return;
    } on ArgumentError {
      return;
    }
    apply(value);
  }
}
