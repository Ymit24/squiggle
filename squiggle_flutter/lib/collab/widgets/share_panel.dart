import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:squiggle_flutter/collab/collab.dart';
import 'package:squiggle_flutter/collab/widgets/share_session_view.dart';
import 'package:squiggle_flutter/collab/widgets/share_start_form.dart';
import 'package:squiggle_flutter/widgets/squiggle_button.dart';
import 'package:squiggle_flutter/widgets/squiggle_dialog.dart';

/// Hosts or joins a session, or shows the one that is running.
class SharePanel extends StatelessWidget {
  const SharePanel({super.key});

  @override
  Widget build(BuildContext context) {
    final collab = context.watch<Collab>();
    final session = collab.session;

    return SquiggleDialog(
      title: 'Share canvas',
      icon: Icons.group_add_rounded,
      content: SingleChildScrollView(
        child: session == null
            ? const ShareStartForm()
            : ShareSessionView(session: session),
      ),
      actions: [
        if (session != null)
          SquiggleButton(
            onPressed: collab.leave,
            label: session.isHost ? 'Stop hosting' : 'Disconnect',
            variant: SquiggleButtonVariant.danger,
          ),
        SquiggleButton(
          onPressed: () => Navigator.of(context).pop(),
          label: 'Close',
          variant: SquiggleButtonVariant.ghost,
        ),
      ],
    );
  }
}
