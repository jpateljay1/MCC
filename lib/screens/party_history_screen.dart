import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../services/db_helper.dart';
import '../models/models.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import '../services/pdf_service.dart';
import 'create_bill_screen.dart';
import 'pdf_preview_screen.dart';
import '../main.dart';

class PartyHistoryScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Party History'),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: metalGradient,
          ),
        ),
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          if (provider.parties.isEmpty) {
            return const Center(child: Text('No parties yet.'));
          }
          return ListView.builder(
            itemCount: provider.parties.length,
            itemBuilder: (context, index) {
              final party = provider.parties[index];
              return Card(
                child: ListTile(
                  title: Text(party.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Udhar: \Rs${party.totalUdhar} | Cash: \Rs${party.totalCash}'),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PartyDetailScreen(party: party),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class PartyDetailScreen extends StatefulWidget {
  final Party party;
  const PartyDetailScreen({Key? key, required this.party}) : super(key: key);

  @override
  _PartyDetailScreenState createState() => _PartyDetailScreenState();
}

class _PartyDetailScreenState extends State<PartyDetailScreen> {
  List<Bill> _bills = [];
  bool _isLoading = true;
  Party? _party;

  @override
  void initState() {
    super.initState();
    _party = widget.party;
    _loadBills();
  }

  Future<void> _loadBills() async {
    final updatedParty = await DBHelper.instance.getPartyById(_party?.id ?? widget.party.id!);
    final bills = await DBHelper.instance.getBillsForParty(widget.party.id!);
    setState(() {
      if (updatedParty != null) {
        _party = updatedParty;
      }
      _bills = bills;
      _isLoading = false;
    });
  }

  Future<void> _shareBill(Bill bill) async {
    if (_party == null) return;
    final items = await DBHelper.instance.getItemsForBill(bill.id!);
    final allBills = await DBHelper.instance.getBillsForParty(_party!.id!);
    final pdfBytes = await PdfService.generateBillPdf(bill, _party!, items, allBills);
    await Printing.sharePdf(bytes: pdfBytes, filename: 'bill_${bill.id}.pdf');
  }

  Future<void> _deleteBill(Bill bill) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Bill'),
        content: const Text('Are you sure you want to delete this bill? This will reverse the party balances.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      final provider = Provider.of<AppProvider>(context, listen: false);
      await provider.deleteBill(bill.id!);
      _loadBills(); // Refresh UI
    }
  }

  Future<void> _confirmDeleteParty() async {
    if (_party == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Party'),
        content: const Text('Are you sure you want to delete this party? This will permanently delete all bills and history associated with this party.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      final provider = Provider.of<AppProvider>(context, listen: false);
      await provider.deleteParty(_party!.id!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Party deleted successfully!')));
        Navigator.pop(context); // Go back to previous screen
      }
    }
  }

  Future<void> _editBill(Bill bill) async {
    if (_party == null) return;
    final items = await DBHelper.instance.getItemsForBill(bill.id!);
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CreateBillScreen(editBill: bill, party: _party, editItems: items),
      ),
    );
    if (result == true) {
      _loadBills(); // Refresh UI
    }
  }

  Future<void> _viewPdf(Bill bill) async {
    if (_party == null) return;
    final items = await DBHelper.instance.getItemsForBill(bill.id!);
    final allBills = await DBHelper.instance.getBillsForParty(_party!.id!);
    
    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PdfPreviewScreen(
            bill: bill,
            party: _party!,
            items: items,
            allBills: allBills,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentPartyName = _party?.name ?? widget.party.name;
    return Scaffold(
      appBar: AppBar(
        title: Text('$currentPartyName History'),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: metalGradient,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: _confirmDeleteParty,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _bills.isEmpty
              ? const Center(child: Text('No bills found.'))
              : ListView.builder(
                  itemCount: _bills.length,
                  itemBuilder: (context, index) {
                    final bill = _bills[index];
                    final paymentSuffix = bill.paymentBy != null && bill.paymentBy!.isNotEmpty ? ' (${bill.paymentBy})' : '';
                    return Card(
                      child: ListTile(
                        onTap: () => _viewPdf(bill),
                        leading: CircleAvatar(
                          backgroundColor: bill.type == 'Cash' ? Colors.green : Colors.red,
                          child: Text(bill.type[0], style: const TextStyle(color: Colors.white)),
                        ),
                        title: Text(bill.type == 'Cash' 
                            ? 'Payment Received #${bill.id}$paymentSuffix - Rs${bill.totalAmount}' 
                            : 'Bill #${bill.id} - Rs${bill.totalAmount}'),
                        subtitle: Text(
                          DateFormat('dd MMM yyyy').format(bill.date) + 
                          (bill.remarks != null && bill.remarks!.isNotEmpty ? ' | Remarks: ${bill.remarks}' : '')
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(Icons.share, color: Theme.of(context).primaryColor),
                              onPressed: () => _shareBill(bill),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.orange),
                              onPressed: () => _editBill(bill),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteBill(bill),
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
