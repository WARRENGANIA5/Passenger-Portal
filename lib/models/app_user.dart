class AppUser {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    this.passengerIdNumber = '',
    this.homeAddress = '',
    this.notifyTripUpdates = true,
    this.notifyPromotions = false,
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String passengerIdNumber;
  final String homeAddress;
  final bool notifyTripUpdates;
  final bool notifyPromotions;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  AppUser copyWith({
    String? fullName,
    String? email,
    String? phone,
    String? passengerIdNumber,
    String? homeAddress,
    bool? notifyTripUpdates,
    bool? notifyPromotions,
  }) {
    return AppUser(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      passengerIdNumber: passengerIdNumber ?? this.passengerIdNumber,
      homeAddress: homeAddress ?? this.homeAddress,
      notifyTripUpdates: notifyTripUpdates ?? this.notifyTripUpdates,
      notifyPromotions: notifyPromotions ?? this.notifyPromotions,
    );
  }
}
