import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Draws a small filled circle with a white border — the same "dot" marker
/// style Admin's GIS Monitoring uses for vehicles and "your location"
/// (gsu-go/src/components/Map/FleetMap.jsx's `vehicleIcon`/
/// `myLocationIcon`, both a `SymbolPath.CIRCLE` at scale 8 / stroke 3),
/// instead of Google's default pin/balloon shape, so a point looks the same
/// across all three apps. Default size mirrors that same on-screen size.
Future<BitmapDescriptor> createDotMarkerIcon(
  Color fillColor, {
  double diameter = 20,
  double borderWidth = 3,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final radius = diameter / 2;
  final center = Offset(radius, radius);
  final ringRadius = radius - borderWidth / 2;

  canvas.drawCircle(center, ringRadius, Paint()
    ..color = fillColor
    ..style = PaintingStyle.fill);
  canvas.drawCircle(
    center,
    ringRadius,
    Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth,
  );

  final picture = recorder.endRecording();
  final image = await picture.toImage(diameter.round(), diameter.round());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return BitmapDescriptor.bytes(bytes!.buffer.asUint8List(), width: diameter, height: diameter);
}

/// Draws a rounded map-pin silhouette with a bold white letter label — the
/// same "A"/"B" pin style Admin's GIS Monitoring uses for a Directions
/// origin/destination (gsu-go/src/components/Map/FleetMap.jsx's `pinIcon`),
/// instead of Google's default balloon marker, so a chosen point looks the
/// same across all three apps. The tip sits at the image's bottom-center,
/// matching a Marker's default (0.5, 1.0) anchor, so it points exactly at
/// the coordinate the same way Google's default marker does.
Future<BitmapDescriptor> createPinMarkerIcon(
  Color fillColor,
  String label, {
  double width = 24,
  double height = 32,
  double borderWidth = 2.5,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final headRadius = width / 2 - borderWidth / 2;
  final headCenter = Offset(width / 2, headRadius + borderWidth / 2);
  final tip = Offset(width / 2, height - borderWidth / 2);

  final fillPaint = Paint()
    ..color = fillColor
    ..style = PaintingStyle.fill;
  final strokePaint = Paint()
    ..color = Colors.white
    ..style = PaintingStyle.stroke
    ..strokeWidth = borderWidth;

  final tailPath = Path()
    ..moveTo(headCenter.dx - headRadius * 0.55, headCenter.dy + headRadius * 0.6)
    ..lineTo(tip.dx, tip.dy)
    ..lineTo(headCenter.dx + headRadius * 0.55, headCenter.dy + headRadius * 0.6)
    ..close();
  canvas.drawPath(tailPath, fillPaint);

  canvas.drawCircle(headCenter, headRadius, fillPaint);
  canvas.drawCircle(headCenter, headRadius, strokePaint);

  final textPainter = TextPainter(
    text: TextSpan(
      text: label,
      style: TextStyle(color: Colors.white, fontSize: headRadius * 1.05, fontWeight: FontWeight.w800, height: 1),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  textPainter.paint(canvas, headCenter - Offset(textPainter.width / 2, textPainter.height / 2));

  final picture = recorder.endRecording();
  final image = await picture.toImage(width.round(), height.round());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return BitmapDescriptor.bytes(bytes!.buffer.asUint8List(), width: width, height: height);
}
