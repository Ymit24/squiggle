import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:squiggle_flutter/widgets/squiggle_button.dart';

/// One invitation link with a button that copies it.
class ShareLinkRow extends StatefulWidget {
  const ShareLinkRow({super.key, required this.link});

  final String link;

  @override
  State<ShareLinkRow> createState() => _ShareLinkRowState();
}

class _ShareLinkRowState extends State<ShareLinkRow> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 8,
      children: [
        Expanded(child: SelectableText(widget.link, maxLines: 1)),
        SquiggleButton(
          onPressed: _copy,
          icon: _copied ? Icons.check_rounded : Icons.copy_rounded,
          label: _copied ? 'Copied' : 'Copy link',
          variant: SquiggleButtonVariant.secondary,
          compact: true,
        ),
      ],
    );
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.link));
    if (mounted) setState(() => _copied = true);
  }
}
