import 'package:flutter/material.dart';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
import '../models/purchase.dart';
import '../services/purchase_service.dart';

class CustomerPurchasesScreen extends StatefulWidget {
  const CustomerPurchasesScreen({super.key});

  @override
  State<CustomerPurchasesScreen> createState() => _CustomerPurchasesScreenState();
}

class _CustomerPurchasesScreenState extends State<CustomerPurchasesScreen> {
  final PurchaseService _purchaseService = PurchaseService();
  List<Purchase> _purchases = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPurchases();
  }

  Future<void> _loadPurchases() async {
    try {
      final purchases = await _purchaseService.getAllPurchases();
      setState(() {
        _purchases = purchases;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading purchases: $e')),
        );
      }
    }
  }

  Future<void> _downloadExcel() async {
    try {
      final excel = Excel.createExcel();
      final sheet = excel['Customer Purchases'];

      // Add headers for detailed ticket information
      sheet.appendRow([
        TextCellValue('Purchase ID'),
        TextCellValue('Customer Name'),
        TextCellValue('Customer Phone'),
        TextCellValue('Ticket ID'),
        TextCellValue('Ticket Type'),
        TextCellValue('Price'),
        TextCellValue('Quantity'),
        TextCellValue('Purchase Date'),
        TextCellValue('Event Date'),
        TextCellValue('Event Time'),
        TextCellValue('Status'),
        TextCellValue('Used Date'),
        TextCellValue('QR Code Data'),
      ]);

      // Add data rows - one row per ticket
      for (final purchase in _purchases) {
        for (final ticket in purchase.tickets) {
          sheet.appendRow([
            TextCellValue(purchase.id),
            TextCellValue(purchase.customerName),
            TextCellValue(purchase.customerPhone ?? ''),
            TextCellValue(ticket.ticketId),
            TextCellValue(ticket.ticketTypeName),
            TextCellValue(ticket.price.toStringAsFixed(2)),
            TextCellValue(ticket.quantity.toString()),
            TextCellValue(ticket.purchaseDate.toString().split(' ')[0]),
            TextCellValue(ticket.eventDate.toString().split(' ')[0]),
            TextCellValue(ticket.eventTime),
            TextCellValue(ticket.status.name),
            TextCellValue(ticket.usedDate?.toString().split(' ')[0] ?? ''),
            TextCellValue(ticket.qrCodeData),
          ]);
        }
      }

      // Save file
      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'customer_purchases_detailed_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(excel.encode()!);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Detailed Excel file saved: $fileName')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating Excel file: $e')),
        );
      }
    }
  }

  Future<void> _shareExcel() async {
    try {
      final excel = Excel.createExcel();
      final sheet = excel['Customer Purchases'];

      // Add headers for detailed ticket information
      sheet.appendRow([
        TextCellValue('Purchase ID'),
        TextCellValue('Customer Name'),
        TextCellValue('Customer Phone'),
        TextCellValue('Ticket ID'),
        TextCellValue('Ticket Type'),
        TextCellValue('Price'),
        TextCellValue('Quantity'),
        TextCellValue('Purchase Date'),
        TextCellValue('Event Date'),
        TextCellValue('Event Time'),
        TextCellValue('Status'),
        TextCellValue('Used Date'),
        TextCellValue('QR Code Data'),
      ]);

      // Add data rows - one row per ticket
      for (final purchase in _purchases) {
        for (final ticket in purchase.tickets) {
          sheet.appendRow([
            TextCellValue(purchase.id),
            TextCellValue(purchase.customerName),
            TextCellValue(purchase.customerPhone ?? ''),
            TextCellValue(ticket.ticketId),
            TextCellValue(ticket.ticketTypeName),
            TextCellValue(ticket.price.toStringAsFixed(2)),
            TextCellValue(ticket.quantity.toString()),
            TextCellValue(ticket.purchaseDate.toString().split(' ')[0]),
            TextCellValue(ticket.eventDate.toString().split(' ')[0]),
            TextCellValue(ticket.eventTime),
            TextCellValue(ticket.status.name),
            TextCellValue(ticket.usedDate?.toString().split(' ')[0] ?? ''),
            TextCellValue(ticket.qrCodeData),
          ]);
        }
      }

      // Create temporary file for sharing
      final directory = await getTemporaryDirectory();
      final fileName = 'customer_purchases_detailed_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(excel.encode()!);

      // Share the file
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Detailed Customer Purchases Report',
        subject: 'Customer Purchases Excel Report',
      );

      // Clean up temporary file
      await file.delete();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sharing Excel file: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Purchases'),
        backgroundColor: Colors.blue,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _purchases.isNotEmpty ? _shareExcel : null,
            tooltip: 'Share Excel',
          ),
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: _purchases.isNotEmpty ? _downloadExcel : null,
            tooltip: 'Download Excel',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _purchases.isEmpty
              ? const Center(child: Text('No purchases found'))
              : ListView.builder(
                  itemCount: _purchases.length,
                  itemBuilder: (context, index) {
                    final purchase = _purchases[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Purchase ID: ${purchase.id}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  '\$${purchase.totalAmount.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text('Customer: ${purchase.customerName}'),
                            if (purchase.customerPhone != null)
                              Text('Phone: ${purchase.customerPhone}'),
                            Text('Date: ${purchase.purchaseDate.toString().split(' ')[0]}'),
                            const SizedBox(height: 8),
                            Text(
                              'Tickets: ${purchase.tickets.length}',
                              style: const TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}