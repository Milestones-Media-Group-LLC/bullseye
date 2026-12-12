import 'package:material_ui/material_ui.dart';

/// The form owns only its fields. The pantry itself lives in the notifier.
class AddItemSheet extends StatefulWidget {
  const AddItemSheet({required this.onSave, super.key});

  final Future<bool> Function(String name, int quantity, DateTime expiresOn) onSave;

  @override
  State<AddItemSheet> createState() => _AddItemSheetState();
}

enum _Submit { idle, saving, failed }

class _AddItemSheetState extends State<AddItemSheet> {
  final _name = TextEditingController();
  final _quantity = TextEditingController(text: '1');
  DateTime _expiresOn = DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 7));
  var _submit = _Submit.idle;

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    setState(() => _submit = _Submit.saving);
    final saved = await widget.onSave(name, int.tryParse(_quantity.text) ?? 1, _expiresOn);
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
    } else {
      setState(() => _submit = _Submit.failed);
    }
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiresOn,
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today.add(const Duration(days: 365 * 3)),
    );
    if (picked != null && mounted) setState(() => _expiresOn = picked);
  }

  @override
  Widget build(BuildContext context) {
    final saving = _submit == _Submit.saving;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.viewInsetsOf(context).bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Add to pantry', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Item'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _quantity,
            decoration: const InputDecoration(labelText: 'Quantity'),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 4),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Expires'),
            subtitle: Text(MaterialLocalizations.of(context).formatMediumDate(_expiresOn)),
            trailing: const Icon(Icons.event_outlined),
            onTap: _pickDate,
          ),
          if (_submit == _Submit.failed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Not saved. The pantry could not be reached; try again.',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: saving ? null : _save,
            child: Text(saving ? 'Saving' : 'Add to pantry'),
          ),
        ],
      ),
    );
  }
}
