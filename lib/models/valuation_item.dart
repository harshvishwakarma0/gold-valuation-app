class ValuationItem {
  final String id;
  String description;
  int totalArticles;       // number of pieces
  double grossWeight;      // grams
  double stoneWeight;      // grams (non-gold deduction — stones/settings)
  double netWeight;        // grams (grossWeight - stoneWeight)

  // Gold valuation
  double finenessPercent;  // e.g. 91.6 for 22k, 75.0 for 18k
  double goldRateValuation; // gold rate used for this item (₹/g)
  double goldRatePerKarat;  // derived: goldRateValuation × (fineness/100)
  double goldValue;         // netWeight × goldRatePerKarat

  // Diamond
  double diamondWeightCt;  // carats
  double diamondRate;       // ₹ per carat
  double diamondValue;      // diamondWeightCt × diamondRate

  // Final
  double appraisedValue;   // goldValue + diamondValue

  // Legacy field — kept for backwards compatibility in existing saved data
  double totalPrice;

  ValuationItem({
    required this.id,
    this.description = '',
    this.totalArticles = 1,
    this.grossWeight = 0.0,
    this.stoneWeight = 0.0,
    this.netWeight = 0.0,
    this.finenessPercent = 91.6,
    this.goldRateValuation = 0.0,
    this.goldRatePerKarat = 0.0,
    this.goldValue = 0.0,
    this.diamondWeightCt = 0.0,
    this.diamondRate = 0.0,
    this.diamondValue = 0.0,
    this.appraisedValue = 0.0,
    this.totalPrice = 0.0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'description': description,
        'total_articles': totalArticles,
        'gross_weight': grossWeight,
        'stone_weight': stoneWeight,
        'net_weight': netWeight,
        'fineness_percent': finenessPercent,
        'gold_rate_valuation': goldRateValuation,
        'gold_rate_per_karat': goldRatePerKarat,
        'gold_value': goldValue,
        'diamond_weight_ct': diamondWeightCt,
        'diamond_rate': diamondRate,
        'diamond_value': diamondValue,
        'appraised_value': appraisedValue,
        'total_price': totalPrice,
      };

  factory ValuationItem.fromJson(Map<String, dynamic> json) => ValuationItem(
        id: json['id'] as String,
        description: json['description'] as String? ?? '',
        totalArticles: (json['total_articles'] as num?)?.toInt() ?? 1,
        grossWeight: (json['gross_weight'] as num?)?.toDouble() ?? 0.0,
        stoneWeight: (json['stone_weight'] as num?)?.toDouble() ?? 0.0,
        netWeight: (json['net_weight'] as num?)?.toDouble() ?? 0.0,
        finenessPercent: (json['fineness_percent'] as num?)?.toDouble() ?? 91.6,
        goldRateValuation:
            (json['gold_rate_valuation'] as num?)?.toDouble() ?? 0.0,
        goldRatePerKarat:
            (json['gold_rate_per_karat'] as num?)?.toDouble() ?? 0.0,
        goldValue: (json['gold_value'] as num?)?.toDouble() ?? 0.0,
        diamondWeightCt:
            (json['diamond_weight_ct'] as num?)?.toDouble() ?? 0.0,
        diamondRate: (json['diamond_rate'] as num?)?.toDouble() ?? 0.0,
        diamondValue: (json['diamond_value'] as num?)?.toDouble() ?? 0.0,
        appraisedValue: (json['appraised_value'] as num?)?.toDouble() ?? 0.0,
        totalPrice: (json['total_price'] as num?)?.toDouble() ?? 0.0,
      );

  ValuationItem copyWith({
    String? id,
    String? description,
    int? totalArticles,
    double? grossWeight,
    double? stoneWeight,
    double? netWeight,
    double? finenessPercent,
    double? goldRateValuation,
    double? goldRatePerKarat,
    double? goldValue,
    double? diamondWeightCt,
    double? diamondRate,
    double? diamondValue,
    double? appraisedValue,
    double? totalPrice,
  }) =>
      ValuationItem(
        id: id ?? this.id,
        description: description ?? this.description,
        totalArticles: totalArticles ?? this.totalArticles,
        grossWeight: grossWeight ?? this.grossWeight,
        stoneWeight: stoneWeight ?? this.stoneWeight,
        netWeight: netWeight ?? this.netWeight,
        finenessPercent: finenessPercent ?? this.finenessPercent,
        goldRateValuation: goldRateValuation ?? this.goldRateValuation,
        goldRatePerKarat: goldRatePerKarat ?? this.goldRatePerKarat,
        goldValue: goldValue ?? this.goldValue,
        diamondWeightCt: diamondWeightCt ?? this.diamondWeightCt,
        diamondRate: diamondRate ?? this.diamondRate,
        diamondValue: diamondValue ?? this.diamondValue,
        appraisedValue: appraisedValue ?? this.appraisedValue,
        totalPrice: totalPrice ?? this.totalPrice,
      );
}
