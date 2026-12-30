import 'package:flutter/material.dart';

/// Asks for a backup password and pops with it, or with null if cancelled.
class BackupPasswordDialog extends StatefulWidget {
  /// True when choosing a password for a new backup, false when opening one.
  final bool isNew;
  final String? errorText;

  const BackupPasswordDialog({super.key, required this.isNew, this.errorText});

  static const int minLength = 12;

  @override
  State<BackupPasswordDialog> createState() => _BackupPasswordDialogState();
}

class _BackupPasswordDialogState extends State<BackupPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_passwordController.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.isNew ? 'Encrypt Backup' : 'Unlock Backup'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.isNew
                  ? 'Choose a password for this backup file. Without it the '
                      'backup can never be opened, so keep it somewhere safe.'
                  : 'Enter the password you chose when you made this backup.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _passwordController,
              autofocus: true,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Backup Password',
                errorText: widget.errorText,
                errorMaxLines: 2,
              ),
              validator: (v) {
                if (v!.isEmpty) return 'Required';
                if (widget.isNew && v.length < BackupPasswordDialog.minLength) {
                  return 'Use at least ${BackupPasswordDialog.minLength} characters';
                }
                return null;
              },
              onFieldSubmitted: widget.isNew ? null : (_) => _submit(),
            ),
            if (widget.isNew) ...[
              const SizedBox(height: 16),
              TextFormField(
                controller: _confirmController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Confirm Password'),
                validator: (v) =>
                    v != _passwordController.text ? 'Passwords do not match' : null,
                onFieldSubmitted: (_) => _submit(),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(widget.isNew ? 'Encrypt' : 'Unlock'),
        ),
      ],
    );
  }
}
