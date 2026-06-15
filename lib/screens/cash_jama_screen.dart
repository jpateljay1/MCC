import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/models.dart';
import '../main.dart';

class CashJamaScreen extends StatefulWidget {
  @override
  _CashJamaScreenState createState() => _CashJamaScreenState();
}

class _CashJamaScreenState extends State<CashJamaScreen> {
  final TextEditingController _partyNameController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();
  TextEditingController? _autocompleteController;
  String _paymentBy = 'Cash'; // Default to 'Cash'

  @override
  void dispose() {
    _partyNameController.dispose();
    _amountController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _submitCash() async {
    FocusScope.of(context).unfocus();
    final partyName = _partyNameController.text.trim();
    final amountText = _amountController.text.trim();
    final remarks = _remarksController.text.trim();
    
    if (partyName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter Party Name')));
      return;
    }
    
    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a valid amount')));
      return;
    }

    final provider = Provider.of<AppProvider>(context, listen: false);
    
    final item = BillItem(
      billId: 0,
      qty: 1,
      particular: 'Payment Received',
      rate: amount,
      amount: amount,
    );

    await provider.saveBill(
      partyName,
      'Cash',
      DateTime.now(),
      [item],
      amount,
      paymentBy: _paymentBy,
      remarks: remarks.isNotEmpty ? remarks : null,
    );

    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cash Payment Submitted!')));
    
    setState(() {
      _partyNameController.clear();
      _autocompleteController?.clear();
      _amountController.clear();
      _remarksController.clear();
      _paymentBy = 'Cash';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Submit Cash Payment'),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: metalGradient,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Cash Jama', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.green)),
            const SizedBox(height: 20),
            Consumer<AppProvider>(
              builder: (context, provider, child) {
                final partyNames = provider.parties.map((p) => p.name).toList();
                return Autocomplete<String>(
                  optionsBuilder: (TextEditingValue textEditingValue) {
                    if (textEditingValue.text == '') {
                      return partyNames;
                    }
                    return partyNames.where((String option) {
                      return option.toLowerCase().contains(textEditingValue.text.toLowerCase());
                    });
                  },
                  onSelected: (String selection) {
                    _partyNameController.text = selection;
                  },
                  fieldViewBuilder: (BuildContext context, TextEditingController fieldTextEditingController, FocusNode fieldFocusNode, VoidCallback onFieldSubmitted) {
                    _autocompleteController = fieldTextEditingController;
                    fieldTextEditingController.addListener(() {
                      _partyNameController.text = fieldTextEditingController.text;
                    });
                    return TextField(
                      controller: fieldTextEditingController,
                      focusNode: fieldFocusNode,
                      decoration: const InputDecoration(
                        labelText: 'Party Name', 
                        border: OutlineInputBorder()
                      ),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Amount (Rs)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              initialValue: _paymentBy,
              decoration: const InputDecoration(
                labelText: 'Payment By',
                border: OutlineInputBorder(),
              ),
              items: <String>['RTGS', 'UPI', 'Cash', 'Other'].map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: (String? newValue) {
                setState(() {
                  _paymentBy = newValue!;
                });
              },
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _remarksController,
              maxLength: 50,
              decoration: const InputDecoration(
                labelText: 'Remarks (Max 50 characters)',
                border: OutlineInputBorder(),
                counterText: '',
              ),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, padding: const EdgeInsets.symmetric(vertical: 15)),
              onPressed: _submitCash,
              child: const Text('Submit Cash', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }
}
