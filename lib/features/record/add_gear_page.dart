import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/sport_filter_sheet.dart';

/// Page for adding Shoes or Bike gear and returning the saved [GearItem].
class AddGearPage extends ConsumerStatefulWidget {
  const AddGearPage({super.key});

  @override
  ConsumerState<AddGearPage> createState() => _AddGearPageState();
}

class _AddGearPageState extends ConsumerState<AddGearPage> {
  static const _shoeBrands = <String>[
    'Nike',
    'Adidas',
    'ASICS',
    'HOKA',
    'Brooks',
    'New Balance',
    'Saucony',
    'On',
    'Mizuno',
    'Puma',
    'Salomon',
    'Altra',
    'Reebok',
    'Under Armour',
  ];

  static const _bikeTypes = <String>[
    'Mountain Bike',
    'Cross Bike',
    'Road Bike',
    'TT Bike',
    'Gravel Bike',
  ];

  static const _notifyDistancesKm = <int>[
    400,
    500,
    600,
    700,
    800,
    900,
    1000,
    1100,
    1200,
  ];

  GearType _gearType = GearType.shoes;
  Set<String> _selectedSportIds = {};
  List<String> _selectedSportNames = [];

  // Shoes state
  String _selectedShoeBrand = '';
  bool _notifyEnabled = false;
  int _notifyKm = 700;

  // Bike state
  String _selectedBikeType = '';
  final TextEditingController _bikeBrandController = TextEditingController();
  final TextEditingController _weightKgController = TextEditingController();

  // Shared text fields
  final TextEditingController _modelController = TextEditingController();
  final TextEditingController _nicknameController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  @override
  void dispose() {
    _bikeBrandController.dispose();
    _weightKgController.dispose();
    _modelController.dispose();
    _nicknameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDefaultSports() async {
    final allowedCategories = _gearType == GearType.shoes
        ? const ['Foot Sports']
        : const ['Cycle Sports'];
    final chosen = await showMultiSportFilterSheet(
      context,
      selectedSportIds: _selectedSportIds,
      allowedCategories: allowedCategories,
    );
    if (chosen != null && mounted) {
      setState(() {
        _selectedSportIds = chosen.map((s) => s.id).toSet();
        _selectedSportNames = chosen.map((s) => s.name).toList();
      });
    }
  }

  Future<void> _pickOptionFromSheet({
    required String title,
    required List<String> options,
    required String current,
    required ValueChanged<String> onSelected,
  }) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return DraggableScrollableSheet(
          initialChildSize: 0.55,
          minChildSize: 0.35,
          maxChildSize: 0.85,
          expand: false,
          builder: (sheetContext, scrollController) {
            return Material(
              color: Styles.surface,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(Radii.card),
                ),
                side: BorderSide(color: Styles.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: SafeArea(
                top: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 10),
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Styles.borderStrong,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                color: Styles.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.close,
                              color: Styles.textSecondary,
                            ),
                            onPressed: () => Navigator.of(sheetContext).pop(),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: options.length,
                        itemBuilder: (context, index) {
                          final option = options[index];
                          final isSelected = option == current;
                          return ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(Radii.chip),
                            ),
                            tileColor: isSelected
                                ? Styles.surfaceHighlight
                                : Colors.transparent,
                            title: Text(
                              option,
                              style: TextStyle(
                                color: isSelected
                                    ? Styles.textPrimary
                                    : Styles.textSecondary,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                            trailing: isSelected
                                ? const Icon(
                                    Icons.check,
                                    color: Styles.primaryLight,
                                  )
                                : null,
                            onTap: () => Navigator.of(sheetContext).pop(option),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (picked != null && mounted) {
      onSelected(picked);
    }
  }

  Future<void> _saveGear() async {
    final brand = _gearType == GearType.shoes
        ? _selectedShoeBrand.trim()
        : _bikeBrandController.text.trim();
    final gear = GearItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      type: _gearType,
      defaultSports: _selectedSportNames,
      brand: brand,
      model: _modelController.text.trim(),
      nickname: _nicknameController.text.trim(),
      notes: _notesController.text.trim(),
      notifyAtKm: _gearType == GearType.shoes && _notifyEnabled
          ? _notifyKm
          : null,
      bikeType: _gearType == GearType.bike && _selectedBikeType.isNotEmpty
          ? _selectedBikeType
          : null,
      weightKg: _gearType == GearType.bike
          ? double.tryParse(_weightKgController.text.trim())
          : null,
      createdAt: DateTime.now(),
    );
    await ref.read(gearListProvider.notifier).addGear(gear);
    if (!mounted) return;
    Navigator.of(context).pop(gear);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Styles.canvas,
      appBar: AppBar(
        backgroundColor: Styles.canvas,
        foregroundColor: Styles.textPrimary,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Add Gear',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          TextButton(
            onPressed: _saveGear,
            child: const Text(
              'SAVE',
              style: TextStyle(
                color: Styles.primaryLight,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const _FieldLabel('Gear Type'),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Styles.fieldFill,
              borderRadius: BorderRadius.circular(Radii.field),
              border: Border.all(color: Styles.border),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<GearType>(
                value: _gearType,
                isExpanded: true,
                dropdownColor: Styles.surfaceElevated,
                style: const TextStyle(
                  color: Styles.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
                items: GearType.values
                    .map(
                      (t) => DropdownMenuItem<GearType>(
                        value: t,
                        child: Text(t.label),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null || value == _gearType) return;
                  setState(() {
                    _gearType = value;
                    _selectedSportIds = {};
                    _selectedSportNames = [];
                  });
                },
              ),
            ),
          ),
          const SizedBox(height: 18),
          const _FieldLabel('Default Sports'),
          const SizedBox(height: 6),
          _SelectorBox(
            label: _selectedSportNames.isEmpty
                ? 'Default Sports'
                : _selectedSportNames.join(', '),
            isPlaceholder: _selectedSportNames.isEmpty,
            onTap: _pickDefaultSports,
          ),
          const SizedBox(height: 18),
          if (_gearType == GearType.shoes) ..._buildShoesFields(),
          if (_gearType == GearType.bike) ..._buildBikeFields(),
        ],
      ),
    );
  }

  List<Widget> _buildShoesFields() {
    return [
      const _FieldLabel('Brand'),
      const SizedBox(height: 6),
      _SelectorBox(
        label: _selectedShoeBrand.isEmpty ? 'Brand' : _selectedShoeBrand,
        isPlaceholder: _selectedShoeBrand.isEmpty,
        onTap: () => _pickOptionFromSheet(
          title: 'Select Shoe Brand',
          options: _shoeBrands,
          current: _selectedShoeBrand,
          onSelected: (value) => setState(() => _selectedShoeBrand = value),
        ),
      ),
      const SizedBox(height: 18),
      const _FieldLabel('Model'),
      const SizedBox(height: 6),
      _StyledTextField(controller: _modelController, hint: 'Model'),
      const SizedBox(height: 18),
      const _FieldLabel('Nickname'),
      const SizedBox(height: 6),
      _StyledTextField(controller: _nicknameController, hint: 'Nickname'),
      const SizedBox(height: 18),
      _StyledTextField(
        controller: _notesController,
        hint: 'Notes',
        maxLines: 3,
      ),
      const SizedBox(height: 16),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        value: _notifyEnabled,
        activeColor: Styles.primary,
        title: const Text(
          'Notify me when I have reached',
          style: TextStyle(
            color: Styles.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        onChanged: (value) => setState(() => _notifyEnabled = value ?? false),
      ),
      Opacity(
        opacity: _notifyEnabled ? 1.0 : 0.45,
        child: _SelectorBox(
          key: const Key('notify_km_box'),
          label: '$_notifyKm km',
          isPlaceholder: !_notifyEnabled,
          enabled: _notifyEnabled,
          onTap: () => _pickOptionFromSheet(
            title: 'Notify at Distance',
            options: _notifyDistancesKm.map((km) => '$km km').toList(),
            current: '$_notifyKm km',
            onSelected: (value) {
              final parsed = int.tryParse(value.split(' ').first);
              if (parsed != null) {
                setState(() => _notifyKm = parsed);
              }
            },
          ),
        ),
      ),
      const SizedBox(height: 10),
      const Text(
        'The general industry recommendation is to replace shoes between 500 and 800 kilometers to prevent injury',
        style: TextStyle(
          color: Styles.textSecondary,
          fontSize: 12,
          height: 1.4,
        ),
      ),
    ];
  }

  List<Widget> _buildBikeFields() {
    return [
      const _FieldLabel('Nickname'),
      const SizedBox(height: 6),
      _StyledTextField(controller: _nicknameController, hint: 'Nickname'),
      const SizedBox(height: 18),
      const _FieldLabel('Bike Type'),
      const SizedBox(height: 6),
      _SelectorBox(
        label: _selectedBikeType.isEmpty ? 'Bike Type' : _selectedBikeType,
        isPlaceholder: _selectedBikeType.isEmpty,
        onTap: () => _pickOptionFromSheet(
          title: 'Bike Type',
          options: _bikeTypes,
          current: _selectedBikeType,
          onSelected: (value) => setState(() => _selectedBikeType = value),
        ),
      ),
      const SizedBox(height: 18),
      const _FieldLabel('Brand'),
      const SizedBox(height: 6),
      _StyledTextField(controller: _bikeBrandController, hint: 'Brand'),
      const SizedBox(height: 18),
      const _FieldLabel('Model'),
      const SizedBox(height: 6),
      _StyledTextField(controller: _modelController, hint: 'Model'),
      const SizedBox(height: 18),
      const _FieldLabel('Weight (kg)'),
      const SizedBox(height: 6),
      _StyledTextField(
        controller: _weightKgController,
        hint: 'Weight (kg)',
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
      const SizedBox(height: 18),
      _StyledTextField(
        controller: _notesController,
        hint: 'Notes',
        maxLines: 3,
      ),
    ];
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Styles.textSecondary,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _SelectorBox extends StatelessWidget {
  final String label;
  final bool isPlaceholder;
  final bool enabled;
  final VoidCallback onTap;

  const _SelectorBox({
    super.key,
    required this.label,
    required this.isPlaceholder,
    this.enabled = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Styles.fieldFill,
        borderRadius: BorderRadius.circular(Radii.field),
        border: Border.all(color: Styles.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.field),
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: isPlaceholder
                          ? Styles.textMuted
                          : Styles.textPrimary,
                      fontSize: 14.5,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Styles.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StyledTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final int maxLines;
  final TextInputType? keyboardType;

  const _StyledTextField({
    required this.controller,
    required this.hint,
    this.maxLines = 1,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      style: const TextStyle(color: Styles.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Styles.textMuted),
        filled: true,
        fillColor: Styles.fieldFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.field),
          borderSide: const BorderSide(color: Styles.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.field),
          borderSide: const BorderSide(color: Styles.borderGlow),
        ),
      ),
    );
  }
}
