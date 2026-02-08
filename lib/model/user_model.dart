class User {
  final String name;
  final String email;
  final String phone;
  final String address;

  User({
    this.name = '',
    this.email = '',
    this.phone = '',
    this.address = '',
  });

  User copyWith({
    String? name,
    String? email,
    String? phone,
    String? address,
  }) {
    return User(
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
    );
  }
}
