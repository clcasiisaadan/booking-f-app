class ProductModel {
  final dynamic pid;
  final String id;
  final String title;
  final String category;
  final String city;
  final String neighborhood;
  final String shortDescription;
  final String longDescription;
  final String imageUrl;
  final String imgUrl;
  final double price;
  final double costPrice;
  final double rating;
  final int review;
  final int qty;
  final bool isSelected;
  final String ownerId;
  final String phone;
  final String whatsapp;

  ProductModel({
    this.pid,
    required this.id,
    required this.title,
    required this.category,
    required this.city,
    required this.neighborhood,
    required this.shortDescription,
    required this.longDescription,
    required this.imageUrl,
    String? imgUrl,
    required this.price,
    this.costPrice = 0.0,
    this.rating = 5.0,
    this.review = 1,
    this.qty = 1,
    this.isSelected = false,
    this.ownerId = '',
    this.phone = '',
    this.whatsapp = '',
  }) : imgUrl = imgUrl ?? imageUrl;

  factory ProductModel.fromMap(Map<String, dynamic> map, String documentId) {
    // Si nabadgalyo leh uga soo saar shortDescription ama availableTimes
    String parsedShortDesc = '';
    var timesData = map['availableTimes'] ?? map['shortDescription'];
    if (timesData is List) {
      parsedShortDesc = timesData.map((e) => e?.toString() ?? '').join(', ');
    } else if (timesData != null) {
      parsedShortDesc = timesData.toString();
    }

    // Sawirka si sugan u baadh
    String rawImage = map['image'] ?? map['imageUrl'] ?? map['imgUrl'] ?? '';
    String parsedImage = rawImage.toString();
    
    // Haddii sawirku yahay mid aan sax ahayn ama asset khaldan, ka dhig mid madax-bannaan ama default ah
    if (parsedImage == 'ww' || parsedImage == '1112' || parsedImage.isEmpty) {
      parsedImage = 'https://images.unsplash.com/photo-1508098682722-e99c43a406b2?q=80&w=1000&auto=format&fit=crop';
    }

    return ProductModel(
      pid: map['pid']?.toString() ?? documentId,
      id: documentId,
      title: map['title']?.toString() ?? map['name']?.toString() ?? map['stadiumName']?.toString() ?? 'Garoon',
      category: map['category']?.toString() ?? 'All',
      city: map['city']?.toString() ?? '',
      neighborhood: map['neighborhood']?.toString() ?? map['area']?.toString() ?? '',
      shortDescription: parsedShortDesc,
      longDescription: map['longDescription']?.toString() ?? '',
      imageUrl: parsedImage,
      imgUrl: parsedImage,
      price: _parseToDouble(map['price']),
      costPrice: _parseToDouble(map['costPrice']),
      rating: _parseToDouble(map['rating'] ?? 5.0),
      review: _parseInt(map['review'] ?? map['reviews'] ?? 1),
      qty: _parseInt(map['qty'] ?? 1),
      isSelected: map['isSelected'] == true,
      ownerId: map['ownerId']?.toString() ?? '',
      phone: map['phone']?.toString() ?? map['phoneNumber']?.toString() ?? '',
      whatsapp: map['whatsapp']?.toString() ?? map['whatsApp']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pid': pid,
      'title': title,
      'category': category,
      'city': city,
      'neighborhood': neighborhood,
      'shortDescription': shortDescription,
      'longDescription': longDescription,
      'imageUrl': imageUrl,
      'imgUrl': imgUrl,
      'price': price,
      'costPrice': costPrice,
      'rating': rating,
      'review': review,
      'qty': qty,
      'isSelected': isSelected,
      'ownerId': ownerId,
      'phone': phone,
      'whatsapp': whatsapp,
    };
  }

  ProductModel copyWith({
    dynamic pid,
    String? id,
    String? title,
    String? category,
    String? city,
    String? neighborhood,
    String? shortDescription,
    String? longDescription,
    String? imageUrl,
    String? imgUrl,
    double? price,
    double? costPrice,
    double? rating,
    int? review,
    int? qty,
    bool? isSelected,
    String? ownerId,
    String? phone,
    String? whatsapp,
  }) {
    return ProductModel(
      pid: pid ?? this.pid,
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      city: city ?? this.city,
      neighborhood: neighborhood ?? this.neighborhood,
      shortDescription: shortDescription ?? this.shortDescription,
      longDescription: longDescription ?? this.longDescription,
      imageUrl: imageUrl ?? this.imageUrl,
      imgUrl: imgUrl ?? this.imgUrl,
      price: price ?? this.price,
      costPrice: costPrice ?? this.costPrice,
      rating: rating ?? this.rating,
      review: review ?? this.review,
      qty: qty ?? this.qty,
      isSelected: isSelected ?? this.isSelected,
      ownerId: ownerId ?? this.ownerId,
      phone: phone ?? this.phone,
      whatsapp: whatsapp ?? this.whatsapp,
    );
  }

  static double _parseToDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is int) return value.toDouble();
    if (value is double) return value;
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static int _parseInt(dynamic value) {
    if (value == null) return 1;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 1;
    return 1;
  }
}