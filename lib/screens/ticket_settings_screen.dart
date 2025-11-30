import 'package:flutter/material.dart';
import '../models/ticket_settings.dart';
import '../models/ticket_type.dart';
import '../services/ticket_settings_service.dart';

class TicketSettingsScreen extends StatefulWidget {
  const TicketSettingsScreen({super.key});

  @override
  State<TicketSettingsScreen> createState() => _TicketSettingsScreenState();
}

class _TicketSettingsScreenState extends State<TicketSettingsScreen> {
  final TicketSettingsService _service = TicketSettingsService();
  TicketSettings? _settings;
  bool _isLoading = true;
  bool _isSaving = false;


  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);
    try {
      final settings = await _service.getTicketSettings();
      setState(() {
        _settings = settings ?? TicketSettings(ticketTypes: [], capacityLimit: 0);
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load settings: $e')),
        );
      }
    }
  }


  void _addTicketType() {
    _showTicketTypeDialog();
  }

  void _editTicketType(TicketType type) {
    _showTicketTypeDialog(existingType: type);
  }

  void _deleteTicketType(TicketType type) {
    setState(() {
      _settings = _settings!.copyWith(
        ticketTypes: _settings!.ticketTypes.where((t) => t.id != type.id).toList(),
      );
    });
  }

  Future<void> _saveSettings() async {
    if (_settings == null) return;

    setState(() => _isSaving = true);
    try {
      await _service.updateTicketSettings(_settings!);
      setState(() => _isSaving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Settings saved successfully')),
        );
      }
    } catch (e) {
      setState(() => _isSaving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save settings: $e')),
        );
      }
    }
  }

  void _showTicketTypeDialog({TicketType? existingType}) {
    final isEditing = existingType != null;
    final nameController = TextEditingController(text: existingType?.name ?? '');
    final priceController = TextEditingController(text: existingType?.price.toString() ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEditing ? 'Edit Ticket Type' : 'Add Ticket Type'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Type Name'),
            ),
            TextField(
              controller: priceController,
              decoration: const InputDecoration(labelText: 'Price (Rs.)'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final name = nameController.text.trim();
              final price = double.tryParse(priceController.text) ?? 0.0;

              if (name.isEmpty || price <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter valid name and price')),
                );
                return;
              }

              if (isEditing) {
                final updatedType = existingType.copyWith(name: name, price: price);
                setState(() {
                  final index = _settings!.ticketTypes.indexWhere((t) => t.id == existingType.id);
                  if (index != -1) {
                    final updatedTypes = List<TicketType>.from(_settings!.ticketTypes);
                    updatedTypes[index] = updatedType;
                    _settings = _settings!.copyWith(ticketTypes: updatedTypes);
                  }
                });
              } else {
                final newType = TicketType(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: name,
                  price: price,
                );
                setState(() {
                  _settings = _settings!.copyWith(
                    ticketTypes: [..._settings!.ticketTypes, newType],
                  );
                });
              }

              Navigator.of(context).pop();
            },
            child: Text(isEditing ? 'Update' : 'Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ticket Settings'),
        backgroundColor: Colors.orange,
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _saveSettings,
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Ticket Types',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  onPressed: _addTicketType,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Type'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _settings!.ticketTypes.isEmpty
                  ? const Center(
                      child: Text('No ticket types configured'),
                    )
                  : ListView.builder(
                      itemCount: _settings!.ticketTypes.length,
                      itemBuilder: (context, index) {
                        final type = _settings!.ticketTypes[index];
                        return Card(
                          child: ListTile(
                            title: Text(type.name),
                            subtitle: Text('Rs. ${type.price.toStringAsFixed(2)}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  onPressed: () => _editTicketType(type),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  onPressed: () => _deleteTicketType(type),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}