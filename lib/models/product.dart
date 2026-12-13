class Product {
  const Product({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.wholesaleValue,
    required this.wholesaleCurrency,
    required this.profitValue,
    required this.profitCurrency,
    required this.saleUsd,
    this.imageFile,
    this.seq = 0,
  });

  final String id;
  final String name;
  final String categoryId;
  final double wholesaleValue;
  final String wholesaleCurrency; // USD | SYP
  final double profitValue;
  final String profitCurrency; // USD | SYP
  final double saleUsd;
  final String? imageFile; // اسم الملف داخل مجلد صور التطبيق
  final int seq;

  Product copyWith({String? categoryId, int? seq}) => Product(
        id: id,
        name: name,
        categoryId: categoryId ?? this.categoryId,
        wholesaleValue: wholesaleValue,
        wholesaleCurrency: wholesaleCurrency,
        profitValue: profitValue,
        profitCurrency: profitCurrency,
        saleUsd: saleUsd,
        imageFile: imageFile,
        seq: seq ?? this.seq,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'category_id': categoryId,
        'wholesale_value': wholesaleValue,
        'wholesale_currency': wholesaleCurrency,
        'profit_value': profitValue,
        'profit_currency': profitCurrency,
        'sale_usd': saleUsd,
        'image_file': imageFile ?? '',
        'seq': seq,
      };

  factory Product.fromMap(Map<String, Object?> m) {
    final img = m['image_file'] as String?;
    return Product(
      id: m['id'] as String,
      name: m['name'] as String,
      categoryId: (m['category_id'] as String?) ?? '',
      wholesaleValue: (m['wholesale_value'] as num).toDouble(),
      wholesaleCurrency: m['wholesale_currency'] as String,
      profitValue: (m['profit_value'] as num).toDouble(),
      profitCurrency: m['profit_currency'] as String,
      saleUsd: (m['sale_usd'] as num).toDouble(),
      imageFile: (img == null || img.isEmpty) ? null : img,
      seq: (m['seq'] as num?)?.toInt() ?? 0,
    );
  }
}
