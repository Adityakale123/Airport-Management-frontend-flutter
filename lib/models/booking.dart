class Booking {
  final int? id;
  final int passengerId;
  final int flightId;
  final String seatNo;
  final String status;
  final String? passengerName;
  final String? flightNumber;

  Booking({
    this.id,
    required this.passengerId,
    required this.flightId,
    required this.seatNo,
    required this.status,
    this.passengerName,
    this.flightNumber,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: json['id'],
      passengerId: json['passengerId'] ?? 0,
      flightId: json['flightId'] ?? 0,
      seatNo: json['seatNo'] ?? '',
      status: json['status'] ?? 'CONFIRMED',
      passengerName: json['passengerName'],
      flightNumber: json['flightNumber'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'passengerId': passengerId,
      'flightId': flightId,
      'seatNo': seatNo,
      'status': status,
    };
  }
}
