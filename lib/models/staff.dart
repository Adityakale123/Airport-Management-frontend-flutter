class Staff {
  final int? id;
  final String name;
  final String role;
  final String? assignedFlight;

  Staff({this.id, required this.name, required this.role, this.assignedFlight});

  factory Staff.fromJson(Map<String, dynamic> json) {
    return Staff(
      id: json['id'],
      name: json['name'] ?? '',
      role: json['role'] ?? 'STAFF',
      assignedFlight: json['assignedFlight'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'role': role,
      'assignedFlight': assignedFlight,
    };
  }
}
