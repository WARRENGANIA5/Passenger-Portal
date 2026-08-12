import 'dart:async';

import 'package:flutter/material.dart';

import '../services/place_search_service.dart';
import '../theme/app_theme.dart';

/// A text field that searches OpenStreetMap places as the user types
/// (debounced, so it doesn't fire a request on every keystroke) and lists
/// matches below it. Calls [onSelected] with the chosen place, then clears
/// itself — mirrors the Admin dashboard's GIS Monitoring search box
/// (gsu-go/src/pages/Map/GISMonitoring.jsx) so all three apps let you type
/// any destination the same way.
class PlaceSearchField extends StatefulWidget {
  const PlaceSearchField({super.key, required this.onSelected, this.hintText = 'Search a place to go…'});

  final ValueChanged<PlaceResult> onSelected;
  final String hintText;

  @override
  State<PlaceSearchField> createState() => _PlaceSearchFieldState();
}

class _PlaceSearchFieldState extends State<PlaceSearchField> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<PlaceResult> _results = [];
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String query) {
    _debounce?.cancel();
    final trimmed = query.trim();
    if (trimmed.length < 3) {
      setState(() {
        _results = [];
        _error = null;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    _debounce = Timer(const Duration(milliseconds: 450), () async {
      try {
        final results = await PlaceSearchService.search(trimmed);
        // The user may have kept typing (and thus started a newer search)
        // while this one was in flight — a stale response landing after a
        // fresher query started would otherwise flash outdated results.
        if (!mounted || _controller.text.trim() != trimmed) return;
        setState(() {
          _results = results;
          _error = results.isEmpty ? 'No matching places found.' : null;
          _loading = false;
        });
      } catch (_) {
        if (!mounted || _controller.text.trim() != trimmed) return;
        setState(() {
          _results = [];
          _error = 'Search failed. Try again.';
          _loading = false;
        });
      }
    });
  }

  void _select(PlaceResult result) {
    widget.onSelected(result);
    _controller.clear();
    setState(() {
      _results = [];
      _error = null;
    });
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          onChanged: _onChanged,
          decoration: InputDecoration(
            hintText: widget.hintText,
            prefixIcon: const Icon(Icons.search, size: 20),
            isDense: true,
          ),
        ),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Searching…', style: TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
          )
        else if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(_error!, style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
          )
        else if (_results.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(10),
            ),
            constraints: const BoxConstraints(maxHeight: 200),
            child: ListView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              itemCount: _results.length,
              itemBuilder: (context, i) {
                final r = _results[i];
                return InkWell(
                  onTap: () => _select(r),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.place_outlined, size: 16, color: AppColors.danger),
                        const SizedBox(width: 8),
                        Expanded(child: Text(r.label, style: const TextStyle(fontSize: 12.5))),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
