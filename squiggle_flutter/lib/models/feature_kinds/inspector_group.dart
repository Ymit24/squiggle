/// Which part of a feature an inspector field styles. The panel names each
/// group once and shows them in this order.
enum InspectorGroup {
  stroke('Stroke'),
  ends('Ends'),
  fill('Fill'),
  text('Text');

  const InspectorGroup(this.label);

  final String label;
}
