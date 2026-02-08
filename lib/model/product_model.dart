import 'dart:convert';

class ProductModel {
  final int pid;
  final String imgUrl;
  final String title;
  final double price;
  final double costPrice;
  final String shortDescription;
  final String longDescription;
  final int review;
  final double rating;
  final String category;
  final String userId; // <-- VARIABLE-KA CUSUB: Si loogu xidho qofka iska leh Cart-iga
  bool isSelected;
  int qty;

  ProductModel({
    required this.pid,
    required this.imgUrl,
    required this.title,
    required this.price,
    this.costPrice = 0.0,
    required this.shortDescription,
    required this.longDescription,
    required this.review,
    required this.rating,
    required this.category,
    this.userId = '', // <-- Waxaan ka dhignay default empty si uusan error u bixin
    this.isSelected = false,
    this.qty = 1,
  });

  // Hubinta Null-ka marka xogta laga soo akhrinayo kaydka (JSON)
  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      pid: json['pid'] as int? ?? 0,
      imgUrl: json['imgUrl'] as String? ?? '',
      title: json['title'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      costPrice: (json['costPrice'] as num?)?.toDouble() ?? 0.0, 
      shortDescription: json['shortDescription'] as String? ?? '',
      longDescription: json['longDescription'] as String? ?? '',
      review: json['review'] as int? ?? 0,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      category: json['category'] as String? ?? 'Others',
      userId: json['userId'] as String? ?? '', // <-- Soo akhrinta UserId
      isSelected: json['isSelected'] ?? false,
      qty: json['qty'] ?? 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pid': pid, 
      'imgUrl': imgUrl, 
      'title': title, 
      'price': price,
      'costPrice': costPrice, 
      'shortDescription': shortDescription, 
      'longDescription': longDescription, 
      'review': review, 
      'rating': rating, 
      'category': category,
      'userId': userId, // <-- Key-ga userId ku dar JSON-ka
      'isSelected': isSelected, 
      'qty': qty,
    };
  }

  // CopyWith si loogu cusboonaysiiyo xogta
  ProductModel copyWith({
    int? pid, String? imgUrl, String? title, double? price, double? costPrice,
    String? shortDescription, String? longDescription, int? review,
    double? rating, String? category, String? userId, bool? isSelected, int? qty,
  }) {
    return ProductModel(
      pid: pid ?? this.pid,
      imgUrl: imgUrl ?? this.imgUrl,
      title: title ?? this.title,
      price: price ?? this.price,
      costPrice: costPrice ?? this.costPrice,
      shortDescription: shortDescription ?? this.shortDescription,
      longDescription: longDescription ?? this.longDescription,
      review: review ?? this.review,
      rating: rating ?? this.rating,
      category: category ?? this.category,
      userId: userId ?? this.userId, // <-- userId halkan ku cusboonaysii
      isSelected: isSelected ?? this.isSelected,
      qty: qty ?? this.qty,
    );
  }
}