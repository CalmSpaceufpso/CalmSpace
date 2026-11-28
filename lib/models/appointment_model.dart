import 'package:cloud_firestore/cloud_firestore.dart';

class AppointmentModel {
  final String id;
  final String psychologistId;
  final String psychologistName;
  final String patientId;
  final String patientName;
  final String slotId;
  final String date;
  final String startTime;
  final String endTime;
  final String status;
  final DateTime createdAt;
  final String? meetingUrl;

  /// Valor de la sesión al agendarla; nulo si el psicólogo no lo había puesto.
  final num? price;

  AppointmentModel({
    required this.id,
    required this.psychologistId,
    required this.psychologistName,
    required this.patientId,
    required this.patientName,
    required this.slotId,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.status,
    required this.createdAt,
    this.meetingUrl,
    this.price,
  });

  factory AppointmentModel.fromFirestore(Map<String, dynamic> data, String id) {
    return AppointmentModel(
      id: id,
      psychologistId: data['psychologistId'] ?? '',
      psychologistName: data['psychologistName'] ?? '',
      patientId: data['patientId'] ?? '',
      patientName: data['patientName'] ?? 'Paciente',
      slotId: data['slotId'] ?? '',
      date: data['date'] ?? '',
      startTime: data['startTime'] ?? '',
      endTime: data['endTime'] ?? '',
      status: data['status'] ?? 'scheduled',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      meetingUrl: data['meetingUrl'],
      price: data['price'] as num?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'psychologistId': psychologistId,
      'psychologistName': psychologistName,
      'patientId': patientId,
      'patientName': patientName,
      'slotId': slotId,
      'date': date,
      'startTime': startTime,
      'endTime': endTime,
      'status': status,
      'createdAt': FieldValue.serverTimestamp(),
      'meetingUrl': meetingUrl,
      if (price != null) 'price': price,
    };
  }
}
