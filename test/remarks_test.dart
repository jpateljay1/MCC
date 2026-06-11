import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:cash_memo_app/models/models.dart';
import 'package:cash_memo_app/services/db_helper.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Bill Model Remarks Tests', () {
    test('toMap and fromMap should preserve remarks', () {
      final date = DateTime.now();
      final bill = Bill(
        id: 12,
        partyId: 5,
        type: 'Cash',
        date: date,
        totalAmount: 1500.50,
        paymentBy: 'Online',
        remarks: 'Received with thanks',
      );

      final map = bill.toMap();
      expect(map['remarks'], 'Received with thanks');

      final fromMapBill = Bill.fromMap(map);
      expect(fromMapBill.id, 12);
      expect(fromMapBill.partyId, 5);
      expect(fromMapBill.type, 'Cash');
      expect(fromMapBill.totalAmount, 1500.50);
      expect(fromMapBill.paymentBy, 'Online');
      expect(fromMapBill.remarks, 'Received with thanks');
    });

    test('remarks can be null', () {
      final date = DateTime.now();
      final bill = Bill(
        partyId: 1,
        type: 'Udhar',
        date: date,
        totalAmount: 100.0,
      );

      final map = bill.toMap();
      expect(map.containsKey('remarks'), true);
      expect(map['remarks'], null);

      final fromMapBill = Bill.fromMap(map);
      expect(fromMapBill.remarks, null);
    });
  });

  group('Database Remarks CRUD Tests', () {
    late DBHelper dbHelper;

    setUp(() async {
      dbHelper = DBHelper.instance;
      dbHelper.databaseName = 'remarks_test.db';
      await dbHelper.close();
      final path = await dbHelper.getDatabasePathStr();
      await databaseFactory.deleteDatabase(path);
    });

    tearDown(() async {
      await dbHelper.close();
    });

    test('Saving and retrieving bills with remarks', () async {
      // Create a party
      final party = await dbHelper.createParty(Party(name: 'Test Customer'));
      expect(party.id, isNotNull);

      // Create a bill with remarks
      final billDate = DateTime(2026, 6, 12);
      final bill = Bill(
        partyId: party.id!,
        type: 'Udhar',
        date: billDate,
        totalAmount: 500.0,
        remarks: 'Sample remark for udhar bill',
      );

      final items = [
        BillItem(billId: 0, qty: 2.0, particular: 'Widget A', rate: 250.0, amount: 500.0)
      ];

      final createdBill = await dbHelper.createBill(bill, items);
      expect(createdBill.remarks, 'Sample remark for udhar bill');
      expect(createdBill.id, isNotNull);

      // Retrieve bills for party and check remarks
      final bills = await dbHelper.getBillsForParty(party.id!);
      expect(bills.length, 1);
      expect(bills.first.remarks, 'Sample remark for udhar bill');

      // Update bill with new remarks
      final updatedBill = Bill(
        id: createdBill.id,
        partyId: party.id!,
        type: 'Udhar',
        date: billDate,
        totalAmount: 600.0,
        remarks: 'Updated remark details',
      );
      final updatedItems = [
        BillItem(billId: createdBill.id!, qty: 3.0, particular: 'Widget A', rate: 200.0, amount: 600.0)
      ];

      await dbHelper.updateBillWithItems(updatedBill, updatedItems);

      // Fetch again to verify
      final retrievedBills = await dbHelper.getBillsForParty(party.id!);
      expect(retrievedBills.length, 1);
      expect(retrievedBills.first.remarks, 'Updated remark details');
      expect(retrievedBills.first.totalAmount, 600.0);
    });
  });
}
