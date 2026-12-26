import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:squiggle_flutter/collab/collab.dart';
import 'package:squiggle_flutter/collab/widgets/share_panel.dart';
import 'package:squiggle_flutter/widgets/squiggle_button.dart';

/// Opens the sharing panel and shows whether a session is running. Absent on
/// web, where browsers cannot listen for connections.
class ShareButton extends StatelessWidget {
  const ShareButton({super.key});

  @override
  Widget build(BuildContext context) {
    final collab = context.watch<Collab?>();
    if (collab == null || kIsWeb) return const SizedBox.shrink();
    final (icon, label, variant) = _appearance(collab);

    return SquiggleButton(
      onPressed: () => _open(context, collab),
      icon: icon,
      label: label,
      variant: variant,
      compact: true,
    );
  }

  (IconData, String, SquiggleButtonVariant) _appearance(Collab collab) {
    if (collab.session case final session?) {
      return (
        Icons.group_rounded,
        'Sharing with ${session.participants.length}',
        SquiggleButtonVariant.primary,
      );
    }
    if (collab.error case final error?) {
      return (Icons.link_off_rounded, error, SquiggleButtonVariant.danger);
    }
    return (Icons.group_add_rounded, 'Share', SquiggleButtonVariant.secondary);
  }

  Future<void> _open(BuildContext context, Collab collab) async {
    await showDialog<void>(
      context: context,
      builder: (_) => const SharePanel(),
    );
    collab.clearError();
  }
}
