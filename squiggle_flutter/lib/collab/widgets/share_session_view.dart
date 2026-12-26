import 'package:flutter/material.dart';
import 'package:squiggle_flutter/collab/collab_session.dart';
import 'package:squiggle_flutter/collab/widgets/share_link_row.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

/// The running session: who is in it and, for the host, the links to send.
class ShareSessionView extends StatelessWidget {
  const ShareSessionView({super.key, required this.session});

  final CollabSession session;

  @override
  Widget build(BuildContext context) {
    final theme = context.squiggleTheme;
    final others = session.participants.values;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: theme.spacing.panelSectionSpacing,
      children: [
        Text(
          session.isHost
              ? 'Send a link to people on your network. Anyone with it can '
                    'edit this canvas.'
              : 'Connected. A copy of this canvas stays in your library.',
        ),
        for (final link in session.links) ShareLinkRow(link: link),
        Text(
          others.isEmpty
              ? 'Nobody else is here yet.'
              : 'Here now: ${others.map((other) => other.name).join(', ')}',
          style: theme.typography.sectionLabel,
        ),
      ],
    );
  }
}
