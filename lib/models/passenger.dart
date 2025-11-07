class Passenger {
  final int? id;
  final String name;
  final String email;
  final String phone;
  final int? flightId;

  Passenger({
    this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.flightId,
  });

  factory Passenger.fromJson(Map<String, dynamic> json) {
    return Passenger(
      id: json['id'],
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      flightId: json['flightId'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'flightId': flightId,
    };
  }
}
