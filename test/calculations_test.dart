import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:cash_memo_app/models/models.dart';
import 'package:cash_memo_app/services/db_helper.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Party Balance Calculations & Edge Cases Tests', () {
    late DBHelper dbHelper;

    setUp(() async {
      dbHelper = DBHelper.instance;
      dbHelper.databaseName = 'calculations_test.db';
      await dbHelper.close();
      final path = await dbHelper.getDatabasePathStr();
      await databaseFactory.deleteDatabase(path);
    });

    tearDown(() async {
      await dbHelper.close();
    });

    test('Initial balance of a new party should be zero', () async {
      final party = await dbHelper.createParty(Party(name: 'Party Zero'));
      expect(party.totalUdhar, 0.0);
      expect(party.totalCash, 0.0);
    });

    test('Creating a bill should update party totals correctly', () async {
      final party = await dbHelper.createParty(Party(name: 'Party A'));

      // 1. Create an Udhar bill of Rs 500
      final bill1 = Bill(
        partyId: party.id!,
        type: 'Udhar',
        date: DateTime.now(),
        totalAmount: 500.0,
      );
      final items1 = [
        BillItem(billId: 0, qty: 2.0, particular: 'Item 1', rate: 250.0, amount: 500.0)
      ];
      await dbHelper.createBill(bill1, items1);

      // Verify Party A udhar total is 500, cash is 0
      final partyUpdated1 = await dbHelper.getPartyById(party.id!);
      expect(partyUpdated1!.totalUdhar, 500.0);
      expect(partyUpdated1.totalCash, 0.0);

      // 2. Create a Cash bill of Rs 300
      final bill2 = Bill(
        partyId: party.id!,
        type: 'Cash',
        date: DateTime.now(),
        totalAmount: 300.0,
      );
      final items2 = [
        BillItem(billId: 0, qty: 1.0, particular: 'Item 2', rate: 300.0, amount: 300.0)
      ];
      await dbHelper.createBill(bill2, items2);

      // Verify Party A totals: udhar is 500, cash is 300
      final partyUpdated2 = await dbHelper.getPartyById(party.id!);
      expect(partyUpdated2!.totalUdhar, 500.0);
      expect(partyUpdated2.totalCash, 300.0);
    });

    test('Editing bill type and amount should adjust party totals correctly', () async {
      final party = await dbHelper.createParty(Party(name: 'Party B'));

      // Create initial Udhar bill of Rs 1000
      final bill = Bill(
        partyId: party.id!,
        type: 'Udhar',
        date: DateTime.now(),
        totalAmount: 1000.0,
      );
      final items = [
        BillItem(billId: 0, qty: 1.0, particular: 'Goods', rate: 1000.0, amount: 1000.0)
      ];
      final createdBill = await dbHelper.createBill(bill, items);

      // Verify initial total
      final p1 = await dbHelper.getPartyById(party.id!);
      expect(p1!.totalUdhar, 1000.0);
      expect(p1.totalCash, 0.0);

      // Edit: Change type to Cash and amount to Rs 800
      final editedBill = Bill(
        id: createdBill.id,
        partyId: party.id!,
        type: 'Cash',
        date: DateTime.now(),
        totalAmount: 800.0,
      );
      final editedItems = [
        BillItem(billId: createdBill.id!, qty: 1.0, particular: 'Goods (Discounted)', rate: 800.0, amount: 800.0)
      ];
      await dbHelper.updateBillWithItems(editedBill, editedItems);

      // Verify totals: udhar should be reverted to 0, cash should be 800
      final p2 = await dbHelper.getPartyById(party.id!);
      expect(p2!.totalUdhar, 0.0);
      expect(p2.totalCash, 800.0);
    });

    test('Deleting a bill should revert party totals correctly', () async {
      final party = await dbHelper.createParty(Party(name: 'Party C'));

      // Create Udhar bill
      final bill = Bill(
        partyId: party.id!,
        type: 'Udhar',
        date: DateTime.now(),
        totalAmount: 450.0,
      );
      final createdBill = await dbHelper.createBill(bill, []);

      // Verify totals
      final p1 = await dbHelper.getPartyById(party.id!);
      expect(p1!.totalUdhar, 450.0);

      // Delete bill
      await dbHelper.deleteBill(createdBill.id!);

      // Verify totals are back to 0
      final p2 = await dbHelper.getPartyById(party.id!);
      expect(p2!.totalUdhar, 0.0);
    });

    test('Switching party in edited bill should adjust totals on both old and new parties', () async {
      final party1 = await dbHelper.createParty(Party(name: 'Old Party'));
      final party2 = await dbHelper.createParty(Party(name: 'New Party'));

      // Create initial bill for Old Party (Udhar = 700)
      final bill = Bill(
        partyId: party1.id!,
        type: 'Udhar',
        date: DateTime.now(),
        totalAmount: 700.0,
      );
      final createdBill = await dbHelper.createBill(bill, []);

      // Verify initial totals
      final p1Old = await dbHelper.getPartyById(party1.id!);
      final p1New = await dbHelper.getPartyById(party2.id!);
      expect(p1Old!.totalUdhar, 700.0);
      expect(p1New!.totalUdhar, 0.0);

      // Edit: Switch party to New Party, and change type to Cash (amount = 600)
      final editedBill = Bill(
        id: createdBill.id,
        partyId: party2.id!,
        type: 'Cash',
        date: DateTime.now(),
        totalAmount: 600.0,
      );
      await dbHelper.updateBillWithItems(editedBill, []);

      // Verify totals:
      // Old Party's udhar should revert to 0.0
      // New Party's cash should increase to 600.0, udhar should remain 0.0
      final p2Old = await dbHelper.getPartyById(party1.id!);
      final p2New = await dbHelper.getPartyById(party2.id!);
      expect(p2Old!.totalUdhar, 0.0);
      expect(p2Old.totalCash, 0.0);
      expect(p2New!.totalUdhar, 0.0);
      expect(p2New.totalCash, 600.0);
    });
  });
}
