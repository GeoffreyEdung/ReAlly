import 'dart:async';
import 'package:flutter/material.dart';
import 'package:really/components/primary/input_field2.dart';
import 'package:really/utils/places_service.dart';
import 'package:really/utils/really_colors.dart';

class AddressAutocompleteField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String hintText;

  const AddressAutocompleteField({
    super.key,
    required this.controller,
    required this.label,
    required this.hintText,
  });

  @override
  State<AddressAutocompleteField> createState() => _AddressAutocompleteFieldState();
}

class _AddressAutocompleteFieldState extends State<AddressAutocompleteField> {
  final PlacesService _placesService = PlacesService();
  List<PlacePrediction> _predictions = [];
  Timer? _debounce;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onSearchChanged);
    _debounce?.cancel();
    super.dispose();
  }

  _onSearchChanged() {
    if (_debounce?.isActive ?? false) _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (widget.controller.text.isNotEmpty && widget.controller.text.length > 2) {
        _getPlaces();
      } else {
        setState(() {
          _predictions = [];
        });
      }
    });
  }

  Future<void> _getPlaces() async {
    setState(() => _isLoading = true);
    final results = await _placesService.getAutocomplete(widget.controller.text);
    if (mounted) {
      setState(() {
        _predictions = results;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InputField2(
          controller: widget.controller,
          label: widget.label,
          hintText: widget.hintText,
          maxLines: 2,
        ),
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.all(8.0),
            child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
          ),
        if (_predictions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: ReallyColors.softBlueGrey, width: 0.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: _predictions.length > 5 ? 5 : _predictions.length,
              separatorBuilder: (context, index) => const Divider(height: 1, thickness: 0.5),
              itemBuilder: (context, index) {
                final prediction = _predictions[index];
                return ListTile(
                  leading: const Icon(Icons.location_on, color: ReallyColors.deepBlue, size: 20),
                  title: Text(prediction.description, style: const TextStyle(fontSize: 13)),
                  onTap: () {
                    // Temporarily remove listener to avoid triggering another API call
                    widget.controller.removeListener(_onSearchChanged);
                    widget.controller.text = prediction.description;
                    setState(() {
                      _predictions = [];
                    });
                    // Re-add listener after a short delay
                    Future.delayed(const Duration(milliseconds: 100), () {
                      if (mounted) widget.controller.addListener(_onSearchChanged);
                    });
                  },
                );
              },
            ),
          ),
      ],
    );
  }
}
