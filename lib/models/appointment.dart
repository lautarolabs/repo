class Appointment {
  final String id;
  final String barberId;
  final String customerName;
  final DateTime appointmentTime;

  Appointment({
    required this.id,
    required this.barberId,
    required this.customerName,
    required this.appointmentTime,
  });
}