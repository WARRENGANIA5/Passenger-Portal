class TrafficAlert {
  const TrafficAlert({
    required this.id,
    required this.road,
    required this.level,
    required this.note,
  });

  factory TrafficAlert.fromFirestore(String id, Map<String, dynamic> data) {
    return TrafficAlert(
      id: id,
      road: (data['road'] as String?) ?? '',
      level: (data['level'] as String?) ?? 'Moderate',
      note: (data['note'] as String?) ?? '',
    );
  }

  final String id;
  final String road;
  final String level;
  final String note;
}
