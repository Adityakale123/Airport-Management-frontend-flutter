class Terminal {
  final int? id;
  final String name;
  final String gateNo;

  Terminal({this.id, required this.name, required this.gateNo});

  factory Terminal.fromJson(Map<String, dynamic> json) {
    return Terminal(
      id: json['id'],
      name: json['name'] ?? '',
      gateNo: json['gateNo'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name, 'gateNo': gateNo};
  }
}
