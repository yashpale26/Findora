import 'package:cloud_firestore/cloud_firestore.dart';

enum ReportType {
  found,
  lost,
}

class ItemReportModel {
  final String id;
  final ReportType type;
  final String userId;
  final String itemName;
  final String? imageUrl;
  final List<String> characteristics;
  final String location;
  final String date;
  final String time;
  final String description;
  final String status;
  final DateTime? createdAt;

  const ItemReportModel({
    required this.id,
    required this.type,
    required this.userId,
    required this.itemName,
    this.imageUrl,
    this.characteristics = const <String>[],
    required this.location,
    required this.date,
    required this.time,
    required this.description,
    this.status = 'active',
    this.createdAt,
  });

  factory ItemReportModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
    ReportType type,
  ) {
  final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
  final dynamic rawCharacteristics = data['characteristics'];
  final List<String> parsedCharacteristics = rawCharacteristics is List
  ? rawCharacteristics
      .map((dynamic item) => item.toString())
      .where((String entry) => entry.trim().isNotEmpty)
      .toList()
      : <String>[];

  final dynamic rawCreatedAt = data['createdAt'];
  final DateTime? createdDate =
  rawCreatedAt is Timestamp ? rawCreatedAt.toDate() : null;

  return ItemReportModel(
  id: doc.id,
  type: type,
  userId: (data['userId'] ?? '').toString(),
  itemName: (data['itemName'] ?? '').toString(),
  imageUrl: data['imageUrl'] as String?,
  characteristics: parsedCharacteristics,
  location: (data['location'] ?? '').toString(),
  date: (data['date'] ?? '').toString(),
  time: (data['time'] ?? '').toString(),
  description: (data['description'] ?? '').toString(),
  status: (data['status'] ?? 'active').toString(),
  createdAt: createdDate,
  );
  }

  Map<String, dynamic> toFirestore() {
  return <String, dynamic>{
  'userId': userId,
  'reportType': type == ReportType.found ? 'found' : 'lost',
  'itemName': itemName.trim(),
  'imageUrl': imageUrl,
  'characteristics': characteristics,
  'location': location.trim(),
  'date': date.trim(),
  'time': time.trim(),
  'description': description.trim(),
  'status': status,
  'createdAt': createdAt != null
  ? Timestamp.fromDate(createdAt!)
      : FieldValue.serverTimestamp(),
  'updatedAt': FieldValue.serverTimestamp(),
  };
  }
}