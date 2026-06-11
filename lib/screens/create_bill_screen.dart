import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../services/db_helper.dart';
import 'pdf_preview_screen.dart';

class CreateBillScreen extends StatefulWidget {
  final Bill? editBill;
  final Party? party;
  final List<BillItem>? editItems;

  const CreateBillScreen({Key? key, this.editBill, this.party, this.editItems}) : super(key: key);

  @override
  _CreateBillScreenState createState() => _CreateBillScreenState();
}

class _CreateBillScreenState extends State<CreateBillScreen> {
  final TextEditingController _partyNameController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();
  TextEditingController? _autocompleteController;
  String _billType = 'Udhar'; // or 'Cash'
  String _paymentBy = 'Cash'; // Default to 'Cash'
  bool _addOpeningBalance = false;
  double _openingBalanceAmount = 0.0;
  Key _listKey = UniqueKey();
  
  List<BillItem> _items = [];
  final List<FocusNode> _particularFocusNodes = [];
  final List<FocusNode> _qtyFocusNodes = [];
  final List<FocusNode> _rateFocusNodes = [];
  
  void _addItem() {
    setState(() {
      _items.add(BillItem(
        billId: 0, 
        qty: 0.0, 
        particular: '', 
        rate: 0.0, 
        amount: 0.0
      ));
      _particularFocusNodes.add(FocusNode());
      _qtyFocusNodes.add(FocusNode());
      _rateFocusNodes.add(FocusNode());
    });
  }

  void _updateItem(int index, String field, String value) {
    var item = _items[index];
    double qty = item.qty;
    String particular = item.particular;
    double rate = item.rate;

    if (field == 'qty') qty = double.tryParse(value) ?? 0.0;
    if (field == 'particular') particular = value;
    if (field == 'rate') rate = double.tryParse(value) ?? 0.0;

    double amount = qty * rate;

    setState(() {
      _items[index] = BillItem(
        id: item.id,
        billId: item.billId,
        qty: qty,
        particular: particular,
        rate: rate,
        amount: amount,
      );
    });
  }

  void _removeItem(int index) {
    setState(() {
      _items.removeAt(index);
      _particularFocusNodes[index].dispose();
      _particularFocusNodes.removeAt(index);
      _qtyFocusNodes[index].dispose();
      _qtyFocusNodes.removeAt(index);
      _rateFocusNodes[index].dispose();
      _rateFocusNodes.removeAt(index);
    });
  }

  double get _totalAmount {
    return _items.fold(0, (sum, item) => sum + item.amount);
  }

  Future<void> _saveAndShare() async {
    FocusScope.of(context).unfocus();
    FocusManager.instance.primaryFocus?.unfocus();
    
    if (_partyNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter Party Name')));
      return;
    }
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please add at least one item')));
      return;
    }

    final remarks = _remarksController.text.trim();

    // Save or Update DB
    final provider = Provider.of<AppProvider>(context, listen: false);
    Bill createdBill;
    
    if (widget.editBill != null) {
      createdBill = await provider.updateBill(
        widget.editBill!.id!,
        _partyNameController.text,
        _billType,
        widget.editBill!.date,
        _items,
        _totalAmount,
        paymentBy: _billType == 'Cash' ? _paymentBy : null,
        remarks: remarks.isNotEmpty ? remarks : null,
      );
    } else {
      if (_addOpeningBalance && _openingBalanceAmount > 0) {
        final pastItem = BillItem(
          billId: 0, 
          qty: 1, 
          particular: 'Opening Balance', 
          rate: _openingBalanceAmount, 
          amount: _openingBalanceAmount
        );
        await provider.saveBill(
          _partyNameController.text, 
          'Udhar', 
          DateTime.now().subtract(const Duration(seconds: 1)), 
          [pastItem], 
          _openingBalanceAmount
        );
      }
      createdBill = await provider.saveBill(
        _partyNameController.text,
        _billType,
        DateTime.now(),
        _items,
        _totalAmount,
        paymentBy: _billType == 'Cash' ? _paymentBy : null,
        remarks: remarks.isNotEmpty ? remarks : null,
      );
    }

    // Fetch required data for PDF
    final party = await DBHelper.instance.getPartyByName(_partyNameController.text);
    if (party == null) return;
    
    final allBills = await DBHelper.instance.getBillsForParty(party.id!);
    final savedItems = List<BillItem>.from(_items);

    if (widget.editBill != null) {
      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PdfPreviewScreen(
              bill: createdBill,
              party: party,
              items: savedItems,
              allBills: allBills,
            ),
          ),
        );
        if (mounted) Navigator.pop(context, true);
      }
    } else {
      // Reset Form in background
      setState(() {
        _partyNameController.clear();
        _autocompleteController?.clear();
        _remarksController.clear();
        _items.clear();
        for (var node in _particularFocusNodes) {
          node.dispose();
        }
        for (var node in _qtyFocusNodes) {
          node.dispose();
        }
        for (var node in _rateFocusNodes) {
          node.dispose();
        }
        _particularFocusNodes.clear();
        _qtyFocusNodes.clear();
        _rateFocusNodes.clear();
        _billType = 'Udhar';
        _paymentBy = 'Cash';
        _addOpeningBalance = false;
        _openingBalanceAmount = 0.0;
        _listKey = UniqueKey();
      });
      _addItem();

      // Show Preview
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PdfPreviewScreen(
              bill: createdBill,
              party: party,
              items: savedItems,
              allBills: allBills,
            ),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _partyNameController.dispose();
    _remarksController.dispose();
    for (var node in _particularFocusNodes) {
      node.dispose();
    }
    for (var node in _qtyFocusNodes) {
      node.dispose();
    }
    for (var node in _rateFocusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.editBill != null && widget.party != null && widget.editItems != null) {
      _partyNameController.text = widget.party!.name;
      _billType = widget.editBill!.type;
      _items = List.from(widget.editItems!);
      _paymentBy = widget.editBill!.paymentBy ?? 'Cash';
      _remarksController.text = widget.editBill!.remarks ?? '';
      for (var i = 0; i < _items.length; i++) {
        _particularFocusNodes.add(FocusNode());
        _qtyFocusNodes.add(FocusNode());
        _rateFocusNodes.add(FocusNode());
      }
    } else {
      _addItem(); // Start with one empty row
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Bill')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Party Info
            Row(
              children: [
                Expanded(
                  child: Consumer<AppProvider>(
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
                ),
                const SizedBox(width: 10),
                DropdownButton<String>(
                  value: _billType,
                  items: <String>['Cash', 'Udhar'].map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    setState(() {
                      _billType = newValue!;
                    });
                  },
                ),
              ],
            ),
            if (_billType == 'Cash') ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Text('Payment By: ', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _paymentBy,
                      decoration: const InputDecoration(
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        border: OutlineInputBorder(),
                        isDense: true,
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
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: _remarksController,
              maxLength: 50,
              decoration: const InputDecoration(
                labelText: 'Remarks (Max 50 characters)',
                border: OutlineInputBorder(),
                isDense: true,
                counterText: '',
              ),
            ),
            const SizedBox(height: 20),
            
            // Items list
            Expanded(
              child: ListView.builder(
                key: _listKey,
                itemCount: _items.length,
                itemBuilder: (context, index) {
                  var item = _items[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextFormField(
                            focusNode: _particularFocusNodes[index],
                            initialValue: item.particular,
                            decoration: const InputDecoration(hintText: 'Particular', isDense: true),
                            onChanged: (v) => _updateItem(index, 'particular', v),
                            textInputAction: TextInputAction.next,
                            onFieldSubmitted: (_) {
                              FocusScope.of(context).requestFocus(_qtyFocusNodes[index]);
                            },
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          flex: 1,
                          child: TextFormField(
                            focusNode: _qtyFocusNodes[index],
                            initialValue: item.qty == 0 ? '' : (item.qty == item.qty.toInt() ? item.qty.toInt().toString() : item.qty.toString()),
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(hintText: 'Qty', isDense: true),
                            onChanged: (v) => _updateItem(index, 'qty', v),
                            textInputAction: TextInputAction.next,
                            onFieldSubmitted: (_) {
                              FocusScope.of(context).requestFocus(_rateFocusNodes[index]);
                            },
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            focusNode: _rateFocusNodes[index],
                            initialValue: item.rate == 0 ? '' : (item.rate == item.rate.toInt() ? item.rate.toInt().toString() : item.rate.toString()),
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(hintText: 'Rate', isDense: true),
                            onChanged: (v) => _updateItem(index, 'rate', v),
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) {
                              FocusScope.of(context).unfocus();
                            },
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          flex: 2,
                          child: Text(
                            item.amount == 0 ? '0' : (item.amount == item.amount.toInt() ? item.amount.toInt().toString() : item.amount.toStringAsFixed(2)),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _removeItem(index),
                        )
                      ],
                    ),
                  );
                },
              ),
            ),
            
            // Add Row button
            TextButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Add Item'),
              onPressed: _addItem,
            ),
            
            if (widget.editBill == null) ...[
              const Divider(),
              Row(
                children: [
                  Checkbox(
                    value: _addOpeningBalance,
                    onChanged: (val) => setState(() => _addOpeningBalance = val!),
                  ),
                  const Text('Set Manual Past Balance'),
                  if (_addOpeningBalance) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Amount (Rs)', isDense: true),
                        onChanged: (val) => _openingBalanceAmount = double.tryParse(val) ?? 0.0,
                      )
                    )
                  ]
                ]
              )
            ],
            
            // Total & Save
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Total: \Rs ${_totalAmount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                ElevatedButton(
                  onPressed: _saveAndShare,
                  child: const Text('Save & Preview'),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
