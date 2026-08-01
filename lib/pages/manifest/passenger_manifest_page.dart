import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/seat.dart';
import '../../services/manifest_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_page.dart';
import '../../widgets/section_card.dart';

class PassengerManifestPage extends StatelessWidget {
  const PassengerManifestPage({super.key});

  @override
  Widget build(BuildContext context) {
    final manifest = context.watch<ManifestService>();
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    final statsRow = Row(
      children: [
        Expanded(child: _StatChip(label: 'Available', value: '${manifest.availableCount}', color: AppColors.success)),
        const SizedBox(width: 12),
        Expanded(child: _StatChip(label: 'Occupied', value: '${manifest.occupiedCount}', color: AppColors.textMuted)),
        const SizedBox(width: 12),
        Expanded(child: _StatChip(label: 'Total Seats', value: '${manifest.totalCount}', color: AppColors.primary)),
      ],
    );

    final seatMapCard = SectionCard(
      title: 'Seat Map',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _legendDot(AppColors.success, 'Available'),
              const SizedBox(width: 16),
              _legendDot(AppColors.textMuted, 'Occupied'),
              const SizedBox(width: 16),
              _legendDot(AppColors.warning, 'Reserved'),
              const SizedBox(width: 16),
              _legendDot(AppColors.primary, 'Selected'),
            ],
          ),
          const SizedBox(height: 20),
          Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    margin: const EdgeInsets.only(bottom: 12),
                    width: 160,
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Center(
                      child: Text('DRIVER', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
                    ),
                  ),
                  for (var r = 0; r < ManifestService.rows; r++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var c = 0; c < ManifestService.columns; c++) ...[
                            _SeatTile(seat: manifest.seats.firstWhere((s) => s.row == r && s.column == c)),
                            if (c == 0) const SizedBox(width: 20) else const SizedBox(width: 10),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (manifest.selectedSeatId != null) ...[
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 12),
            _AssignSeatForm(),
          ],
        ],
      ),
    );

    final manifestListCard = SectionCard(
      title: 'Passenger Manifest',
      trailing: Text('${manifest.manifest.length} boarded', style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
      child: manifest.manifest.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('No passengers assigned yet.', style: TextStyle(color: AppColors.textMuted)),
            )
          : Column(
              children: [
                for (final seat in manifest.manifest) _ManifestRow(seat: seat),
              ],
            ),
    );

    return ResponsivePage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Passenger Manifest & Seat Availability', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text(
            'View seat availability and manage the boarding manifest for your vehicle.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 14),
          ),
          const SizedBox(height: 20),
          statsRow,
          const SizedBox(height: 20),
          if (isWide)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 3, child: seatMapCard),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: manifestListCard),
                ],
              ),
            )
          else
            Column(children: [seatMapCard, const SizedBox(height: 16), manifestListCard]),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadii.sm),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 10),
          Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(width: 6),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted), overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}

class _ManifestRow extends StatelessWidget {
  const _ManifestRow({required this.seat});
  final Seat seat;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(seat.label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(seat.passengerName ?? '', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
          ),
          const Icon(Icons.check_circle, size: 16, color: AppColors.success),
          const SizedBox(width: 4),
          const Text('Boarded', style: TextStyle(fontSize: 12, color: AppColors.success, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

Widget _legendDot(Color color, String label) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
    ],
  );
}

class _SeatTile extends StatelessWidget {
  const _SeatTile({required this.seat});
  final Seat seat;

  Color get _color {
    switch (seat.status) {
      case SeatStatus.available:
        return AppColors.success;
      case SeatStatus.occupied:
        return AppColors.textMuted;
      case SeatStatus.reserved:
        return AppColors.warning;
      case SeatStatus.selected:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final manifest = context.read<ManifestService>();
    final selected = manifest.selectedSeatId == seat.id;
    final color = selected ? AppColors.primary : _color;
    final disabled = seat.status == SeatStatus.occupied || seat.status == SeatStatus.reserved;

    return Tooltip(
      message: seat.passengerName ?? seat.label,
      child: InkWell(
        onTap: disabled ? null : () => manifest.selectSeat(seat.id),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: color.withValues(alpha: disabled ? 0.18 : 0.14),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color, width: selected ? 2 : 1.4),
          ),
          child: Center(
            child: Text(
              seat.label,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
            ),
          ),
        ),
      ),
    );
  }
}

class _AssignSeatForm extends StatefulWidget {
  @override
  State<_AssignSeatForm> createState() => _AssignSeatFormState();
}

class _AssignSeatFormState extends State<_AssignSeatForm> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final manifest = context.watch<ManifestService>();
    final seat = manifest.seats.firstWhere((s) => s.id == manifest.selectedSeatId);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            decoration: InputDecoration(labelText: 'Passenger name for seat ${seat.label}'),
          ),
        ),
        const SizedBox(width: 12),
        PrimaryButton(
          label: 'Confirm Seat',
          expand: false,
          onPressed: () {
            if (_controller.text.trim().isEmpty) return;
            manifest.confirmSelection(_controller.text.trim());
            _controller.clear();
          },
        ),
      ],
    );
  }
}
