import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import '../models/models.dart';
import '../services/pdf_service.dart';
import '../main.dart';

class PdfPreviewScreen extends StatelessWidget {
  final Bill bill;
  final Party party;
  final List<BillItem> items;
  final List<Bill> allBills;

  const PdfPreviewScreen({
    Key? key,
    required this.bill,
    required this.party,
    required this.items,
    required this.allBills,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          bill.type == 'Cash' ? 'Payment Receipt #${bill.id}' : 'Bill #${bill.id}',
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: metalGradient,
          ),
        ),
      ),
      body: PdfPreview(
        build: (format) => PdfService.generateBillPdf(bill, party, items, allBills),
        canChangeOrientation: false,
        canChangePageFormat: false,
        canDebug: false,
        pdfFileName: 'bill_${bill.id}.pdf',
      ),
    );
  }
}
