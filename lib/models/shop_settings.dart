class ShopSettings {
  final String id;
  String shopName;
  String shopAddress;
  String shopPhone;
  String shopGstin;
  String? logoUrl;
  double taxPercent;
  String defaultKarat;
  DateTime updatedAt;

  ShopSettings({
    required this.id,
    this.shopName = 'My Gold Shop',
    this.shopAddress = '',
    this.shopPhone = '',
    this.shopGstin = '',
    this.logoUrl,
    this.taxPercent = 3.0,
    this.defaultKarat = '22k',
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'shop_name': shopName,
        'shop_address': shopAddress,
        'shop_phone': shopPhone,
        'shop_gstin': shopGstin,
        'logo_url': logoUrl,
        'tax_percent': taxPercent,
        'default_karat': defaultKarat,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory ShopSettings.fromJson(Map<String, dynamic> json) => ShopSettings(
        id: json['id'] as String,
        shopName: json['shop_name'] as String? ?? 'My Gold Shop',
        shopAddress: json['shop_address'] as String? ?? '',
        shopPhone: json['shop_phone'] as String? ?? '',
        shopGstin: json['shop_gstin'] as String? ?? '',
        logoUrl: json['logo_url'] as String?,
        taxPercent: (json['tax_percent'] as num?)?.toDouble() ?? 3.0,
        defaultKarat: json['default_karat'] as String? ?? '22k',
        updatedAt: json['updated_at'] != null
            ? DateTime.parse(json['updated_at'] as String)
            : DateTime.now(),
      );

  ShopSettings copyWith({
    String? shopName,
    String? shopAddress,
    String? shopPhone,
    String? shopGstin,
    String? logoUrl,
    double? taxPercent,
    String? defaultKarat,
  }) =>
      ShopSettings(
        id: id,
        shopName: shopName ?? this.shopName,
        shopAddress: shopAddress ?? this.shopAddress,
        shopPhone: shopPhone ?? this.shopPhone,
        shopGstin: shopGstin ?? this.shopGstin,
        logoUrl: logoUrl ?? this.logoUrl,
        taxPercent: taxPercent ?? this.taxPercent,
        defaultKarat: defaultKarat ?? this.defaultKarat,
      );
}

class DiamondRateSetting {
  final String id;
  final double ratePerCarat;
  final DateTime setAt;
  final String? notes;

  DiamondRateSetting({
    required this.id,
    required this.ratePerCarat,
    DateTime? setAt,
    this.notes,
  }) : setAt = setAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'rate_per_carat': ratePerCarat,
        'set_at': setAt.toIso8601String(),
        'notes': notes,
      };

  factory DiamondRateSetting.fromJson(Map<String, dynamic> json) =>
      DiamondRateSetting(
        id: json['id'] as String,
        ratePerCarat: (json['rate_per_carat'] as num).toDouble(),
        setAt: json['set_at'] != null
            ? DateTime.parse(json['set_at'] as String)
            : DateTime.now(),
        notes: json['notes'] as String?,
      );
}

class RateSetting {
  final String id;
  final String karat;
  final double ratePerGram;
  final bool isActive;
  final DateTime createdAt;

  RateSetting({
    required this.id,
    required this.karat,
    required this.ratePerGram,
    this.isActive = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

    Map<String, dynamic> toJson() => {
          'id': id,
          'karat': karat,
          'rate_per_gram': ratePerGram,
          'is_active': isActive,
          'created_at': createdAt.toIso8601String(),
        };

    factory RateSetting.fromJson(Map<String, dynamic> json) => RateSetting(
        id: json['id'] as String,
        karat: json['karat'] as String,
        ratePerGram: (json['rate_per_gram'] as num).toDouble(),
        isActive: json['is_active'] as bool? ?? false,
        createdAt: json['created_at'] != null
            ? DateTime.parse(json['created_at'] as String)
            : DateTime.now(),
      );
}
