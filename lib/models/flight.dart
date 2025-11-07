class Flight {
  final int? id;
  final String number;
  final String source;
  final String destination;
  final String time;
  final String status;

  Flight({
    this.id,
    required this.number,
    required this.source,
    required this.destination,
    required this.time,
    required this.status,
  });

  factory Flight.fromJson(Map<String, dynamic> json) {
    return Flight(
      id: json['id'],
      number: json['number'] ?? '',
      source: json['source'] ?? '',
      destination: json['destination'] ?? '',
      time: json['time'] ?? '',
      status: json['status'] ?? 'SCHEDULED',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'number': number,
      'source': source,
      'destination': destination,
      'time': time,
      'status': status,
    };
  }
}
