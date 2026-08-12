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
    // Seat count (and thus row count) now follows the assigned vehicle's
    // real capacity instead of a fixed grid, so the last row may be
    // partial — derive rows from the actual seats rather than a constant.
    final seatRows = manifest.seats.isEmpty
        ? 0
        : manifest.seats.map((s) => s.row).reduce((a, b) => a > b ? a : b) + 1;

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
                  for (var r = 0; r < seatRows; r++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var c = 0; c < ManifestService.columns; c++) ...[
                            () {
                              final seatsHere = manifest.seats.where((s) => s.row == r && s.column == c);
                              // Capacity may not fill the last row evenly
                              // (e.g. 7 seats / 3 columns leaves one seat
                              // in the final row) — keep the empty cell's
                              // footprint so the grid stays aligned.
                              return seatsHere.isEmpty
                                  ? const SizedBox(width: 46, height: 46)
                                  : _SeatTile(seat: seatsHere.first);
                            }(),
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
    final manifest = context.read<ManifestService>();
    return InkWell(
      onDoubleTap: () => _showEditSeatDialog(context, manifest, seat),
      borderRadius: BorderRadius.circular(8),
      child: Tooltip(
        message: 'Double-tap to rename or remove ${seat.passengerName}',
        child: Padding(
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
        ),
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final manifest = context.read<ManifestService>();
    final selected = manifest.selectedSeatId == seat.id;
    final color = selected ? AppColors.primary : _color;
    final disabled = seat.status == SeatStatus.occupied || seat.status == SeatStatus.reserved;
    final editable = seat.status == SeatStatus.occupied;

    return Tooltip(
      message: editable ? '${seat.passengerName} (double-tap to change)' : seat.passengerName ?? seat.label,
      child: InkWell(
        onTap: disabled ? null : () => manifest.selectSeat(seat.id),
        onDoubleTap: editable ? () => _showEditSeatDialog(context, manifest, seat) : null,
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

void _showEditSeatDialog(BuildContext context, ManifestService manifest, Seat seat) {
  showDialog<void>(
    context: context,
    builder: (_) => _EditSeatDialog(manifest: manifest, seat: seat),
  );
}

class _EditSeatDialog extends StatefulWidget {
  const _EditSeatDialog({required this.manifest, required this.seat});
  final ManifestService manifest;
  final Seat seat;

  @override
  State<_EditSeatDialog> createState() => _EditSeatDialogState();
}

class _EditSeatDialogState extends State<_EditSeatDialog> {
  late final _controller = TextEditingController(text: widget.seat.passengerName);
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String?> Function() action) async {
    setState(() => _busy = true);
    final error = await action();
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Seat ${widget.seat.label} updated.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Seat ${widget.seat.label}'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        enabled: !_busy,
        decoration: const InputDecoration(labelText: 'Passenger name'),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _busy ? null : () => _run(() => widget.manifest.clearSeat(widget.seat.id)),
          child: const Text('Remove passenger'),
        ),
        FilledButton(
          onPressed: _busy || _controller.text.trim().isEmpty
              ? null
              : () => _run(() => widget.manifest.renameSeat(widget.seat.id, _controller.text.trim())),
          child: const Text('Save'),
        ),
      ],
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
          onPressed: () async {
            final name = _controller.text.trim();
            if (name.isEmpty) return;
            final messenger = ScaffoldMessenger.of(context);
            final error = await manifest.confirmSelection(name);
            // confirmSelection clears selectedSeatId immediately (before the
            // Firestore write even finishes), which unmounts this whole form
            // on the next frame — so `_controller` may already be gone by the
            // time the await above resolves. `messenger` was captured before
            // that happened and stays valid (it's tied to the page's own
            // Scaffold, not this form), so the result must still be shown
            // even when this form itself is no longer mounted — otherwise
            // the passenger/driver taps "Confirm Seat" and never finds out
            // whether boarding actually succeeded.
            if (mounted) _controller.clear();
            messenger.showSnackBar(
              SnackBar(
                content: Text(error ?? '$name added to the manifest for seat ${seat.label}.'),
              ),
            );
          },
        ),
      ],
    );
  }
}
