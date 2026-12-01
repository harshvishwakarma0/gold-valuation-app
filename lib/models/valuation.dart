import 'valuation_item.dart';

class Valuation {
  final String id;
  String customerName;
  String customerPhone;
  List<ValuationItem> items;
  double goldRate;
  String goldKarat;
  double taxPercent;
  double grossTotal;
  double netTotal;
  double taxAmount;
  double grandTotal;
  String notes;
  DateTime createdAt;
  DateTime updatedAt;

  Valuation({
    required this.id,
    this.customerName = '',
    this.customerPhone = '',
    required this.items,
    required this.goldRate,
    this.goldKarat = '22k',
    this.taxPercent = 0,
    this.grossTotal = 0,
    this.netTotal = 0,
    this.taxAmount = 0,
    this.grandTotal = 0,
    this.notes = '',
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'customer_name': customerName,
        'customer_phone': customerPhone,
        'items': items.map((e) => e.toJson()).toList(),
        'gold_rate': goldRate,
        'gold_karat': goldKarat,
        'tax_percent': taxPercent,
        'gross_total': grossTotal,
        'net_total': netTotal,
        'tax_amount': taxAmount,
        'grand_total': grandTotal,
        'notes': notes,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory Valuation.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    List<ValuationItem> items = [];
    if (rawItems is List) {
      items = rawItems
          .map((e) => ValuationItem.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return Valuation(
      id: json['id'] as String,
      customerName: json['customer_name'] as String? ?? '',
      customerPhone: json['customer_phone'] as String? ?? '',
      items: items,
      goldRate: (json['gold_rate'] as num?)?.toDouble() ?? 0.0,
      goldKarat: json['gold_karat'] as String? ?? '22k',
      taxPercent: (json['tax_percent'] as num?)?.toDouble() ?? 0.0,
      grossTotal: (json['gross_total'] as num?)?.toDouble() ?? 0.0,
      netTotal: (json['net_total'] as num?)?.toDouble() ?? 0.0,
      taxAmount: (json['tax_amount'] as num?)?.toDouble() ?? 0.0,
      grandTotal: (json['grand_total'] as num?)?.toDouble() ?? 0.0,
      notes: json['notes'] as String? ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : DateTime.now(),
    );
  }
}
