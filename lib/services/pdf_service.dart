import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'dart:typed_data';
import 'dart:convert';
import '../models/models.dart';
import 'db_helper.dart';

class PdfService {
  static Future<Uint8List> generateBillPdf(Bill bill, Party party, List<BillItem> items, [List<Bill>? allBills]) async {
    final pdf = pw.Document();
    final pdfPrimary = PdfColor.fromHex('#2A4250');
    final pdfPrimaryLight = PdfColor.fromHex('#ECEFF1');
    final pdfPrimaryDark = PdfColor.fromHex('#1F323E');

    final dateStr = DateFormat('dd-MM-yyyy').format(bill.date);

    // Load Biller Info
    final billerName = await DBHelper.instance.getSetting('biller_name') ?? '';
    final billerAddress = await DBHelper.instance.getSetting('biller_address') ?? '';
    final billerLogoBase64 = await DBHelper.instance.getSetting('biller_logo');
    
    Uint8List? logoBytes;
    if (billerLogoBase64 != null && billerLogoBase64.isNotEmpty) {
      try {
        logoBytes = base64Decode(billerLogoBase64);
      } catch (_) {
        logoBytes = null;
      }
    }

    pw.Widget _buildBillerHeader() {
      if (billerName.isEmpty && billerAddress.isEmpty && logoBytes == null) {
        return pw.SizedBox();
      }
      return pw.Align(
        alignment: pw.Alignment.topRight,
        child: pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 10),
          child: pw.Row(
            mainAxisSize: pw.MainAxisSize.min,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              if (logoBytes != null) ...[
                pw.Container(
                  width: 40,
                  height: 40,
                  margin: const pw.EdgeInsets.only(right: 10),
                  child: pw.Image(pw.MemoryImage(logoBytes), fit: pw.BoxFit.contain),
                ),
              ],
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  if (billerName.isNotEmpty)
                    pw.Text(billerName, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                  if (billerAddress.isNotEmpty)
                    pw.Text(billerAddress, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                ],
              ),
            ],
          ),
        ),
      );
    }

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: pdfPrimary, width: 1),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _buildBillerHeader(),
                // Header
                pw.Container(
                  color: pdfPrimaryLight,
                  padding: const pw.EdgeInsets.all(5),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(bill.type == 'Cash' 
                          ? (bill.paymentBy != null && bill.paymentBy!.isNotEmpty ? 'PAYMENT RECEIPT (${bill.paymentBy})' : 'PAYMENT RECEIPT')
                          : 'CASH/CREDIT MEMO', 
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: pdfPrimaryDark, fontSize: 18)),
                      pw.Row(children: [
                        pw.Text('Date: '),
                        pw.Container(
                          width: 80,
                          decoration: pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: pdfPrimary, width: 1))),
                          child: pw.Text(dateStr, textAlign: pw.TextAlign.center),
                        ),
                        pw.SizedBox(width: 10),
                        pw.Text('No: '),
                        pw.Container(
                          width: 40,
                          decoration: pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: pdfPrimary, width: 1))),
                          child: pw.Text('${bill.id ?? ''}', textAlign: pw.TextAlign.center),
                        ),
                      ])
                    ]
                  )
                ),
                pw.SizedBox(height: 10),
                
                // Party Details
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Bought of: __________________'),
                    pw.Row(
                      children: [
                        pw.Text('Sold to: '),
                        pw.Container(
                          width: 150,
                          decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 1))),
                          child: pw.Text(party.name, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                        )
                      ]
                    )
                  ]
                ),
                pw.SizedBox(height: 10),
                pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Container(
                    width: 150,
                    decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 1))),
                  )
                ),
                pw.SizedBox(height: 10),

                // Table
                pw.TableHelper.fromTextArray(
                  border: pw.TableBorder.all(color: pdfPrimary, width: 1),
                  headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: pdfPrimaryDark),
                  headerDecoration: pw.BoxDecoration(color: pdfPrimaryLight),
                  cellAlignment: pw.Alignment.center,
                  columnWidths: {
                    0: const pw.FlexColumnWidth(4),
                    1: const pw.FlexColumnWidth(1),
                    2: const pw.FlexColumnWidth(2),
                    3: const pw.FlexColumnWidth(2),
                  },
                  headers: ['Particular', 'Qty.', 'Rate', 'Amount'],
                  data: [
                    ...items.map((item) => [
                      item.particular,
                      item.qty.toString(),
                      item.rate.toStringAsFixed(2),
                      item.amount.toStringAsFixed(2),
                    ]),
                    // Empty rows for padding
                    for(int i=0; i < (10 - items.length); i++)
                      ['', '', '', '']
                  ],
                ),

                // Total Row
                pw.Container(
                  decoration: pw.BoxDecoration(border: pw.Border(
                    left: pw.BorderSide(color: pdfPrimary, width: 1),
                    right: pw.BorderSide(color: pdfPrimary, width: 1),
                    bottom: pw.BorderSide(color: pdfPrimary, width: 1),
                  )),
                  child: pw.Row(
                    children: [
                      pw.Expanded(
                        flex: 7,
                        child: pw.Container(
                          padding: const pw.EdgeInsets.all(5),
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text('E. & O.E.', style: const pw.TextStyle(fontSize: 8)),
                              if (bill.remarks != null && bill.remarks!.isNotEmpty)
                                pw.Text('Remarks: ${bill.remarks}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
                            ],
                          ),
                        )
                      ),
                      pw.Expanded(
                        flex: 2,
                        child: pw.Container(
                          padding: const pw.EdgeInsets.all(5),
                          color: pdfPrimaryLight,
                          child: pw.Text('Total:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: pdfPrimaryDark)),
                        )
                      ),
                      pw.Expanded(
                        flex: 2,
                        child: pw.Container(
                          padding: const pw.EdgeInsets.all(5),
                          child: pw.Text(bill.totalAmount.toStringAsFixed(2), textAlign: pw.TextAlign.center, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                        )
                      )
                    ]
                  )
                ),

                pw.SizedBox(height: 10),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Thank You'),
                    pw.Row(
                      children: [
                        pw.Text('Signature: '),
                        pw.Container(width: 100, decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 1))))
                      ]
                    )
                  ]
                )
              ]
            )
          );
        },
      ),
    );

    if (allBills != null && allBills.isNotEmpty) {
      allBills.sort((a, b) => a.date.compareTo(b.date));
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          header: (pw.Context context) => _buildBillerHeader(),
          build: (pw.Context context) {
            return [
              pw.Header(level: 1, text: 'Account Statement - ${party.name}'),
              pw.TableHelper.fromTextArray(
                border: pw.TableBorder.all(color: pdfPrimary, width: 1),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
                headerDecoration: pw.BoxDecoration(color: pdfPrimary),
                cellAlignment: pw.Alignment.centerLeft,
                columnWidths: {
                  0: const pw.FlexColumnWidth(2),
                  1: const pw.FlexColumnWidth(3),
                  2: const pw.FlexColumnWidth(1.5),
                  3: const pw.FlexColumnWidth(3.5),
                  4: const pw.FlexColumnWidth(2),
                },
                headers: ['Date', 'Type', 'Bill No', 'Remarks', 'Amount'],
                data: allBills.map((b) => [
                  DateFormat('dd-MM-yyyy').format(b.date),
                  b.type == 'Cash' 
                      ? (b.paymentBy != null && b.paymentBy!.isNotEmpty ? 'Payment Received (${b.paymentBy})' : 'Payment Received')
                      : b.type,
                  b.id.toString(),
                  b.remarks ?? '',
                  b.totalAmount.toStringAsFixed(2),
                ]).toList(),
              ),
              pw.SizedBox(height: 10),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('Total Udhar: Rs ${party.totalUdhar.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      pw.Text('Total Cash Jama: Rs ${party.totalCash.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.green)),
                      pw.Divider(),
                      pw.Text('Remaining Balance: Rs ${(party.totalUdhar - party.totalCash).toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16)),
                    ]
                  )
                ]
              )
            ];
          },
        ),
      );
    }

    return pdf.save();
  }
}
