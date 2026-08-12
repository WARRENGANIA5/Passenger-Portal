import 'package:cloud_firestore/cloud_firestore.dart';

/// Writes a "Recent Activities" entry to the `auditLogs` collection Admin's
/// dashboard reads (see gsu-go/src/services/auditService.js's `logAudit`),
/// so a passenger's own actions show up there alongside Admin/Dispatcher
/// ones. Firestore rules cap what a passenger may write here to exactly
/// this shape, so this can never be used to write anything else.
Future<void> logPassengerActivity(String action, String? passengerName) async {
  try {
    await FirebaseFirestore.instance.collection('auditLogs').add({
      'action': action,
      'user': (passengerName != null && passengerName.isNotEmpty) ? passengerName : 'Passenger',
      'date': DateTime.now().toIso8601String(),
    });
  } catch (_) {
    // Non-fatal — mirrors Admin's own logAudit, which never lets a logging
    // failure block the real action it's describing.
  }
}
