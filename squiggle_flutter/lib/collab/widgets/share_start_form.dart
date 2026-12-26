import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:squiggle_flutter/collab/collab.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';
import 'package:squiggle_flutter/widgets/squiggle_button.dart';
import 'package:squiggle_flutter/widgets/squiggle_text_field.dart';

/// Session settings, with buttons to host this canvas or join another.
/// Browsers cannot listen for connections, so on web it only joins.
class ShareStartForm extends StatefulWidget {
  const ShareStartForm({super.key});

  @override
  State<ShareStartForm> createState() => _ShareStartFormState();
}

class _ShareStartFormState extends State<ShareStartForm> {
  late final Collab _collab = context.read<Collab>();
  late final _name = TextEditingController(text: _collab.name);
  late final _port = TextEditingController(text: '${_collab.port}');
  final _link = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _port.dispose();
    _link.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.squiggleTheme;
    final collab = context.watch<Collab>();
    final label = theme.typography.sectionLabel;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: theme.spacing.panelSectionSpacing,
      children: [
        Text('Your name', style: label),
        SquiggleTextField(controller: _name, hintText: 'Shown on your cursor'),
        if (!kIsWeb) ...[
          Text('Host this canvas on port', style: label),
          SquiggleTextField(controller: _port, hintText: 'Port'),
          SquiggleButton(
            onPressed: collab.busy ? null : _host,
            icon: Icons.wifi_tethering_rounded,
            label: 'Start hosting',
          ),
          const Divider(),
        ],
        Text("Join someone else's canvas", style: label),
        SquiggleTextField(
          controller: _link,
          hintText: 'Paste a ws:// link',
          onSubmitted: (_) => _join(),
        ),
        SquiggleButton(
          onPressed: collab.busy ? null : _join,
          icon: Icons.login_rounded,
          label: 'Join',
          variant: SquiggleButtonVariant.secondary,
        ),
        if (collab.error case final error?)
          Text(error, style: TextStyle(color: theme.colors.danger)),
      ],
    );
  }

  void _host() {
    _collab
      ..name = _name.text.trim()
      ..port = int.tryParse(_port.text.trim()) ?? Collab.defaultPort
      ..host();
  }

  void _join() {
    _collab
      ..name = _name.text.trim()
      ..join(_link.text);
  }
}
