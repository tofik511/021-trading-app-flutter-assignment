import 'package:flutter/material.dart';

import '../../providers/watchlist_controller.dart';
import '../../providers/watchlist_state.dart';

/// Asks for a watchlist name. Returns null if cancelled; otherwise a name that
/// passed [validate].
Future<String?> showWatchlistNameDialog(
  BuildContext context, {
  required String title,
  required String actionLabel,
  required WatchlistError? Function(String name) validate,
  String initialName = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _NameDialog(
      title: title,
      actionLabel: actionLabel,
      initialName: initialName,
      validate: validate,
    ),
  );
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.actionLabel,
    required this.initialName,
    required this.validate,
  });

  final String title;
  final String actionLabel;
  final String initialName;
  final WatchlistError? Function(String name) validate;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _text =
      TextEditingController(text: widget.initialName);
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final error = widget.validate(_text.text);
    if (error == null) {
      Navigator.of(context).pop(_text.text);
    } else {
      setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: TextField(
        controller: _text,
        autofocus: true,
        maxLength: WatchlistController.maxNameLength,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: 'Name', errorText: _error),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.actionLabel)),
      ],
    );
  }
}

/// Returns true only if the user confirms.
Future<bool> confirmDeleteWatchlist(BuildContext context, String name) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete watchlist?'),
      content: Text('"$name" and its stock order will be removed.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
