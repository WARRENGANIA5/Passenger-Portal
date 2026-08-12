class AppUser {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    this.department = '',
    this.passengerIdNumber = '',
    this.homeAddress = '',
    this.notifyTripUpdates = true,
    this.photoURL = '',
  });

  factory AppUser.fromFirestore(String uid, String email, Map<String, dynamic> data) {
    return AppUser(
      id: uid,
      fullName: (data['name'] as String?) ?? '',
      email: email,
      phone: (data['phone'] as String?) ?? '',
      department: (data['department'] as String?) ?? '',
      passengerIdNumber: (data['passengerIdNumber'] as String?) ?? '',
      homeAddress: (data['homeAddress'] as String?) ?? '',
      notifyTripUpdates: (data['notifyTripUpdates'] as bool?) ?? true,
      photoURL: (data['photoURL'] as String?) ?? '',
    );
  }

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String department;
  final String passengerIdNumber;
  final String homeAddress;
  final bool notifyTripUpdates;
  final String photoURL;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  Map<String, dynamic> toProfileUpdate() {
    return {
      'name': fullName,
      'phone': phone,
      'passengerIdNumber': passengerIdNumber,
      'homeAddress': homeAddress,
      'notifyTripUpdates': notifyTripUpdates,
    };
  }

  AppUser copyWith({
    String? fullName,
    String? email,
    String? phone,
    String? passengerIdNumber,
    String? homeAddress,
    bool? notifyTripUpdates,
    String? photoURL,
  }) {
    return AppUser(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      department: department,
      passengerIdNumber: passengerIdNumber ?? this.passengerIdNumber,
      homeAddress: homeAddress ?? this.homeAddress,
      notifyTripUpdates: notifyTripUpdates ?? this.notifyTripUpdates,
      photoURL: photoURL ?? this.photoURL,
    );
  }
}
