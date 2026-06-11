class Party {
  final int? id;
  final String name;
  final double totalUdhar;
  final double totalCash;

  Party({
    this.id,
    required this.name,
    this.totalUdhar = 0.0,
    this.totalCash = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'total_udhar': totalUdhar,
      'total_cash': totalCash,
    };
  }

  factory Party.fromMap(Map<String, dynamic> map) {
    return Party(
      id: map['id'],
      name: map['name'],
      totalUdhar: map['total_udhar'] ?? 0.0,
      totalCash: map['total_cash'] ?? 0.0,
    );
  }
}

class Bill {
  final int? id;
  final int partyId;
  final String type; // 'Cash' or 'Udhar'
  final DateTime date;
  final double totalAmount;
  final String? paymentBy;
  final String? remarks;

  Bill({
    this.id,
    required this.partyId,
    required this.type,
    required this.date,
    required this.totalAmount,
    this.paymentBy,
    this.remarks,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'party_id': partyId,
      'type': type,
      'date': date.toIso8601String(),
      'total_amount': totalAmount,
      'payment_by': paymentBy,
      'remarks': remarks,
    };
  }

  factory Bill.fromMap(Map<String, dynamic> map) {
    return Bill(
      id: map['id'],
      partyId: map['party_id'],
      type: map['type'],
      date: DateTime.parse(map['date']),
      totalAmount: map['total_amount'] ?? 0.0,
      paymentBy: map['payment_by'],
      remarks: map['remarks'],
    );
  }
}

class BillItem {
  final int? id;
  final int billId;
  final double qty;
  final String particular;
  final double rate;
  final double amount;

  BillItem({
    this.id,
    required this.billId,
    required this.qty,
    required this.particular,
    required this.rate,
    required this.amount,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bill_id': billId,
      'qty': qty,
      'particular': particular,
      'rate': rate,
      'amount': amount,
    };
  }

  factory BillItem.fromMap(Map<String, dynamic> map) {
    return BillItem(
      id: map['id'],
      billId: map['bill_id'],
      qty: map['qty'],
      particular: map['particular'],
      rate: map['rate'],
      amount: map['amount'] ?? 0.0,
    );
  }
}
