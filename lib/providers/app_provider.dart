import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/db_helper.dart';
import '../services/drive_service.dart';

class AppProvider with ChangeNotifier {
  List<Party> _parties = [];
  List<Party> get parties => _parties;

  String _billerName = '';
  String _billerAddress = '';
  String? _billerLogoBase64;
  bool _autoBackupEnabled = false;

  String get billerName => _billerName;
  String get billerAddress => _billerAddress;
  String? get billerLogoBase64 => _billerLogoBase64;
  bool get autoBackupEnabled => _autoBackupEnabled;

  AppProvider() {
    loadParties();
  }

  Future<void> loadParties() async {
    _parties = await DBHelper.instance.getAllParties();
    _billerName = await DBHelper.instance.getSetting('biller_name') ?? '';
    _billerAddress = await DBHelper.instance.getSetting('biller_address') ?? '';
    _billerLogoBase64 = await DBHelper.instance.getSetting('biller_logo');
    _autoBackupEnabled = (await DBHelper.instance.getSetting('auto_backup')) == '1';
    notifyListeners();
  }

  Future<void> updateBillerInfo(String name, String address, String? logoBase64) async {
    await DBHelper.instance.saveSetting('biller_name', name);
    await DBHelper.instance.saveSetting('biller_address', address);
    if (logoBase64 != null) {
      await DBHelper.instance.saveSetting('biller_logo', logoBase64);
    } else {
      final db = await DBHelper.instance.database;
      await db.delete('settings', where: 'key = ?', whereArgs: ['biller_logo']);
    }
    _billerName = name;
    _billerAddress = address;
    _billerLogoBase64 = logoBase64;
    notifyListeners();
  }

  Future<void> updateAutoBackup(bool enabled) async {
    await DBHelper.instance.saveSetting('auto_backup', enabled ? '1' : '0');
    _autoBackupEnabled = enabled;
    notifyListeners();
  }

  void _triggerAutoBackup() {
    if (_autoBackupEnabled) {
      DriveService().backupDatabase().then((success) {
        print("Auto-backup background run: success=$success");
      }).catchError((e) {
        print("Auto-backup background run: error=$e");
      });
    }
  }

  Future<void> addParty(String name) async {
    final existingParty = await DBHelper.instance.getPartyByName(name);
    if (existingParty == null) {
      await DBHelper.instance.createParty(Party(name: name));
      await loadParties();
      _triggerAutoBackup();
    }
  }

  Future<Bill> saveBill(String partyName, String type, DateTime date, List<BillItem> items, double totalAmount, {String? paymentBy, String? remarks}) async {
    Party? party = await DBHelper.instance.getPartyByName(partyName);
    if (party == null) {
      party = await DBHelper.instance.createParty(Party(name: partyName));
    }

    final bill = Bill(
      partyId: party.id!,
      type: type,
      date: date,
      totalAmount: totalAmount,
      paymentBy: paymentBy,
      remarks: remarks,
    );

    final createdBill = await DBHelper.instance.createBill(bill, items);
    await loadParties(); // Refresh totals
    _triggerAutoBackup();
    return createdBill;
  }

  Future<void> deleteBill(int billId) async {
    await DBHelper.instance.deleteBill(billId);
    await loadParties();
    _triggerAutoBackup();
  }

  Future<void> deleteParty(int partyId) async {
    await DBHelper.instance.deleteParty(partyId);
    await loadParties();
    _triggerAutoBackup();
  }

  Future<Bill> updateBill(int billId, String partyName, String type, DateTime date, List<BillItem> items, double totalAmount, {String? paymentBy, String? remarks}) async {
    Party? party = await DBHelper.instance.getPartyByName(partyName);
    if (party == null) {
      party = await DBHelper.instance.createParty(Party(name: partyName));
    }

    final bill = Bill(
      id: billId,
      partyId: party.id!,
      type: type,
      date: date,
      totalAmount: totalAmount,
      paymentBy: paymentBy,
      remarks: remarks,
    );

    await DBHelper.instance.updateBillWithItems(bill, items);
    await loadParties();
    _triggerAutoBackup();
    return bill;
  }
}
