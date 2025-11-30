import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/purchase.dart';
import '../models/ticket_type.dart';
import '../models/ticket_settings.dart';
import '../services/purchase_service.dart';
import '../services/ticket_settings_service.dart';
import '../services/auth_service.dart';

class SellTicketScreen extends StatefulWidget {
  const SellTicketScreen({super.key});

  @override
  State<SellTicketScreen> createState() => _SellTicketScreenState();
}

class _SellTicketScreenState extends State<SellTicketScreen> {
  final PurchaseService _purchaseService = PurchaseService();
  final TicketSettingsService _settingsService = TicketSettingsService();
  final AuthService _authService = AuthService();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  TicketSettings? _settings;
  Map<TicketType, TextEditingController> _quantityControllers = {};
  Purchase? _createdPurchase;
  bool _isLoading = true;
  bool _isCreating = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    for (final controller in _quantityControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);
    try {
      final settings = await _settingsService.getTicketSettings();
      setState(() {
        _settings =
            settings ?? TicketSettings(ticketTypes: [], capacityLimit: 0);
        // Initialize quantity controllers for each ticket type
        _quantityControllers = {};
        for (final ticketType in _settings!.ticketTypes) {
          _quantityControllers[ticketType] = TextEditingController(text: '0');
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to load settings: $e')));
      }
    }
  }

  Future<void> _createPurchase() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a customer name')),
      );
      return;
    }

    // Collect ticket selections
    final ticketSelections = <TicketType, int>{};
    for (final entry in _quantityControllers.entries) {
      final quantity = int.tryParse(entry.value.text.trim()) ?? 0;
      if (quantity > 0) {
        ticketSelections[entry.key] = quantity;
      }
    }

    if (ticketSelections.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one ticket type with quantity'),
        ),
      );
      return;
    }

    setState(() => _isCreating = true);
    try {
      // Get current user for staff tracking
      final currentUser = await _authService.getCurrentUser();
      if (currentUser == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User not authenticated')),
        );
        setState(() => _isCreating = false);
        return;
      }

      final purchase = await _purchaseService.createPurchase(
        customerName: name,
        customerPhone: _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        ticketSelections: ticketSelections,
        staffId: currentUser.id,
        staffName: currentUser.name,
      );

      setState(() {
        _createdPurchase = purchase;
        _isCreating = false;
      });

      // Clear form
      _nameController.clear();
      _phoneController.clear();
      for (final controller in _quantityControllers.values) {
        controller.text = '0';
      }
    } catch (e) {
      setState(() => _isCreating = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create purchase: $e')),
        );
      }
    }
  }

  void _resetForm() {
    setState(() {
      _createdPurchase = null;
    });
    _nameController.clear();
    _phoneController.clear();
    for (final controller in _quantityControllers.values) {
      controller.text = '0';
    }
  }

  Future<void> _sharePurchaseViaSMS() async {
    if (_createdPurchase == null || _createdPurchase!.customerPhone == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No phone number available for SMS sharing'),
        ),
      );
      return;
    }

    // Format SMS message
    final smsMessage = _formatPurchaseForSMS(_createdPurchase!);

    // Create SMS URL
    final smsUrl =
        'sms:${_createdPurchase!.customerPhone}?body=${Uri.encodeComponent(smsMessage)}';

    try {
      if (await canLaunchUrl(Uri.parse(smsUrl))) {
        await launchUrl(Uri.parse(smsUrl));
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Could not open SMS app')));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error opening SMS: $e')));
    }
  }

  String _formatPurchaseForSMS(Purchase purchase) {
    final buffer = StringBuffer();

    buffer.writeln('🎫 TICKET PURCHASE CONFIRMATION');
    buffer.writeln('Purchase ID: ${purchase.id}');
    buffer.writeln('Customer: ${purchase.customerName}');
    buffer.writeln('');

    buffer.writeln('🎯 TICKETS PURCHASED:');
    for (final ticket in purchase.tickets) {
      buffer.writeln(
        '${ticket.ticketTypeName}: ${ticket.quantity} x Rs.${ticket.price.toStringAsFixed(2)} = Rs.${(ticket.price * ticket.quantity).toStringAsFixed(2)}',
      );
      buffer.writeln('Ticket ID: ${ticket.ticketId}');
      buffer.writeln('');
    }

    buffer.writeln(
      '💰 TOTAL AMOUNT: Rs.${purchase.totalAmount.toStringAsFixed(2)}',
    );
    buffer.writeln('');
    buffer.writeln(
      '📅 Event Date: ${purchase.tickets.first.eventDate.toLocal().toString().split(' ')[0]}',
    );
    buffer.writeln('⏰ Event Time: ${purchase.tickets.first.eventTime}');
    buffer.writeln('');
    buffer.writeln('Thank you for your purchase! 🎉');
    buffer.writeln('Show this message or ticket IDs at the venue.');

    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_createdPurchase != null) {
      return _buildPurchaseDisplay();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sell Ticket'),
        backgroundColor: Colors.green,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Customer Information',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Customer Name *',
                border: OutlineInputBorder(),
                hintText: 'John Doe',
              ),
              keyboardType: TextInputType.name,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'Phone Number (Optional)',
                border: OutlineInputBorder(),
                hintText: '+94 77 123 4567',
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 24),
            const Text(
              'Select Tickets',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (_settings!.ticketTypes.isEmpty)
              const Text(
                'No ticket types available. Please configure ticket types in settings.',
              )
            else
              Column(
                children: _settings!.ticketTypes.map((ticketType) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ticketType.name,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Rs. ${ticketType.price.toStringAsFixed(2)} each',
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: 80,
                            child: TextField(
                              controller: _quantityControllers[ticketType],
                              decoration: const InputDecoration(
                                labelText: 'Qty',
                                border: OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              onChanged: (value) {
                                setState(
                                  () {},
                                ); // Trigger rebuild for total calculation
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Builder(
                            builder: (context) {
                              final quantity =
                                  int.tryParse(
                                    _quantityControllers[ticketType]!.text,
                                  ) ??
                                  0;
                              final total = ticketType.price * quantity;
                              return SizedBox(
                                width: 80,
                                child: Text(
                                  'Rs. ${total.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                  ),
                                  textAlign: TextAlign.right,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Amount:',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Builder(
                      builder: (context) {
                        double totalAmount = 0.0;
                        for (final entry in _quantityControllers.entries) {
                          final quantity = int.tryParse(entry.value.text) ?? 0;
                          totalAmount += entry.key.price * quantity;
                        }
                        return Text(
                          'Rs. ${totalAmount.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isCreating ? null : _createPurchase,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isCreating
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Create Purchase',
                        style: TextStyle(fontSize: 18),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPurchaseDisplay() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Purchase Created'),
        backgroundColor: Colors.green,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _resetForm,
            tooltip: 'Sell Another Ticket',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Card(
              elevation: 8,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                    const Text(
                      'PURCHASE CONFIRMED',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Purchase ID: ${_createdPurchase!.id}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Tickets Purchased:',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ..._createdPurchase!.tickets.map(
                      (ticket) => Card(
                        color: Colors.grey.shade50,
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      ticket.ticketTypeName,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'Qty: ${ticket.quantity}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Unit: Rs. ${ticket.price.toStringAsFixed(2)}',
                                  ),
                                  Text(
                                    'Total: Rs. ${(ticket.price * ticket.quantity).toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              QrImageView(
                                data: ticket.qrCodeData,
                                version: QrVersions.auto,
                                size: 120.0,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                ticket.ticketId,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Grand Total:',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Rs. ${_createdPurchase!.totalAmount.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('Customer: ${_createdPurchase!.customerName}'),
                    if (_createdPurchase!.customerPhone != null) ...[
                      const SizedBox(height: 4),
                      Text('Phone: ${_createdPurchase!.customerPhone}'),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      'Purchased: ${_createdPurchase!.purchaseDate.toLocal().toString()}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _createdPurchase!.customerPhone != null
                        ? _sharePurchaseViaSMS
                        : null,
                    icon: const Icon(Icons.share),
                    label: const Text('Share via SMS'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _resetForm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text(
                      'Sell Another Ticket',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
