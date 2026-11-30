import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../market/domain/entities/category.dart';
import '../../domain/entities/business_registration_failure.dart';
import '../../domain/entities/day_schedule.dart';
import '../../domain/entities/place_suggestion.dart';
import '../../domain/repositories/place_search_repository.dart';
import '../bloc/place_search_cubit.dart';
import 'register_widgets.dart';

/// Business form pieces shared by the registration wizard and the edit page.
/// They are cubit-agnostic: callers pass values in and get changes back.

// ── Category ─────────────────────────────────────────────────────────────

const _categoryPalette = <Color>[
  Color(0xFFFF7043),
  Color(0xFFE91E63),
  Color(0xFFFF9800),
  Color(0xFF00BFA5),
  Color(0xFF2979FF),
  Color(0xFFAB47BC),
  Color(0xFF43A047),
  Color(0xFFEF5350),
  Color(0xFF5C6BC0),
  Color(0xFF00ACC1),
];

IconData _iconForCategory(String? iconHex) {
  if (iconHex == null || iconHex.isEmpty) return Icons.storefront;
  try {
    final clean = iconHex.startsWith('0x') ? iconHex.substring(2) : iconHex;
    // Code point is parsed at runtime, so it can't be const.
    // ignore: non_const_argument_for_const_parameter
    return IconData(int.parse(clean, radix: 16), fontFamily: 'MaterialIcons');
  } catch (_) {
    return Icons.storefront;
  }
}

Color _colorForCategory(MarketCategory category, BuildContext context) {
  final base =
      _categoryPalette[category.id.hashCode.abs() % _categoryPalette.length];
  return Theme.of(context).brightness == Brightness.dark
      ? Color.lerp(base, Colors.white, 0.25)!
      : base;
}

class CategoryCard extends StatelessWidget {
  const CategoryCard({
    super.key,
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final MarketCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? AppColors.purple
        : _colorForCategory(category, context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: selected
              ? context.palette.purpleSurface
              : context.palette.mutedFill,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.purple : context.palette.neutralBorder,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(_iconForCategory(category.icon), color: color, size: 38),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                category.nameEs,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected
                      ? AppColors.purple
                      : context.palette.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Searchable, parent-grouped subcategory selector used in business registration.
/// Root categories (`parentId == null`) act only as section headers.
class GroupedSubcategoryPicker extends StatefulWidget {
  const GroupedSubcategoryPicker({
    super.key,
    required this.categories,
    required this.selectedCategoryId,
    required this.onSelect,
  });

  final List<MarketCategory> categories;
  final String? selectedCategoryId;
  final ValueChanged<MarketCategory> onSelect;

  @override
  State<GroupedSubcategoryPicker> createState() =>
      _GroupedSubcategoryPickerState();
}

class _GroupedSubcategoryPickerState extends State<GroupedSubcategoryPicker> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final cleanQuery = _query.trim().toLowerCase();
    final parents = widget.categories.where((c) => c.isRoot).toList();
    final subcategories = widget.categories.where((c) => !c.isRoot).toList();

    final groups = <(MarketCategory?, List<MarketCategory>)>[];
    for (final parent in parents) {
      final parentMatches =
          cleanQuery.isNotEmpty &&
          parent.nameEs.toLowerCase().contains(cleanQuery);
      final children = subcategories.where((sub) {
        if (sub.parentId != parent.id) return false;
        if (cleanQuery.isEmpty || parentMatches) return true;
        return sub.nameEs.toLowerCase().contains(cleanQuery);
      }).toList();
      if (children.isNotEmpty) groups.add((parent, children));
    }

    // Include any subcategory whose parent wasn't found in the active list.
    final parentIds = {for (final p in parents) p.id};
    final orphans = subcategories.where((sub) {
      if (parentIds.contains(sub.parentId)) return false;
      if (cleanQuery.isEmpty) return true;
      return sub.nameEs.toLowerCase().contains(cleanQuery);
    }).toList();
    if (orphans.isNotEmpty) groups.add((null, orphans));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _searchController,
          onChanged: (value) => setState(() => _query = value),
          decoration: InputDecoration(
            hintText: 'Buscar subcategoría...',
            hintStyle: TextStyle(color: palette.textTertiary, fontSize: 14),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: palette.textSecondary,
              size: 20,
            ),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                  )
                : null,
            filled: true,
            fillColor: palette.mutedFill,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: palette.neutralBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: palette.neutralBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.purple, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 18),
        if (groups.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Text(
              'No encontramos subcategorías con "$_query".',
              textAlign: TextAlign.center,
              style: TextStyle(color: palette.textSecondary),
            ),
          )
        else
          for (final (parent, children) in groups) ...[
            if (parent != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Icon(
                      _iconForCategory(parent.icon),
                      size: 18,
                      color: _colorForCategory(parent, context),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      parent.nameEs,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final sub in children)
                  _SubcategoryChip(
                    category: sub,
                    selected: sub.id == widget.selectedCategoryId,
                    onTap: () => widget.onSelect(sub),
                  ),
              ],
            ),
            const SizedBox(height: 20),
          ],
      ],
    );
  }
}

class _SubcategoryChip extends StatelessWidget {
  const _SubcategoryChip({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final MarketCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final iconColor = selected
        ? AppColors.purple
        : _colorForCategory(category, context);

    return Material(
      color: selected ? palette.purpleSurface : palette.mutedFill,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.purple : palette.neutralBorder,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_iconForCategory(category.icon), color: iconColor, size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  category.nameEs,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? AppColors.purple : palette.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Contact / social ─────────────────────────────────────────────────────
class SocialBadge extends StatelessWidget {
  const SocialBadge({super.key, required this.color, required this.icon});

  final Color color;
  final FaIconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: FaIcon(icon, color: Colors.white, size: 24),
    );
  }
}

class SocialField extends StatelessWidget {
  const SocialField({
    super.key,
    required this.label,
    required this.badge,
    required this.controller,
    required this.onChanged,
    this.keyboardType,
  });

  final String label;
  final Widget badge;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 6),
          Row(
            children: [
              badge,
              const SizedBox(width: 12),
              Expanded(
                child: WizardTextField(
                  controller: controller,
                  keyboardType: keyboardType,
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The fixed "+591" prefix box shown before the WhatsApp number.
class CountryCodeBox extends StatelessWidget {
  const CountryCodeBox({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.palette.border),
      ),
      child: Text(code, style: const TextStyle(fontWeight: FontWeight.w800)),
    );
  }
}

// ── Schedule ─────────────────────────────────────────────────────────────
/// One weekday: open/closed toggle plus one row per shift ("turno"), with
/// "Agregar turno" for split schedules. Reports the whole updated day.
class DayScheduleCard extends StatelessWidget {
  const DayScheduleCard({
    super.key,
    required this.day,
    required this.onChanged,
  });

  final DaySchedule day;
  final ValueChanged<DaySchedule> onChanged;

  Future<void> _pickTime(
    BuildContext context,
    String current,
    ValueChanged<String> onPicked,
  ) async {
    final parts = current.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.first) ?? 8,
      minute: parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      onPicked('${picked.hour}:${picked.minute.toString().padLeft(2, '0')}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOpen = day.isOpen;
    final error = day.validationError;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.palette.faint),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header: day name + status chip + switch ───────────────────
          Row(
            children: [
              Expanded(
                child: Text(
                  day.label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _StatusChip(isOpen: isOpen),
              const SizedBox(width: 4),
              Transform.scale(
                scale: 0.8,
                alignment: Alignment.centerRight,
                child: Switch(
                  value: isOpen,
                  activeThumbColor: Colors.white,
                  activeTrackColor: const Color(0xFF22C55E),
                  onChanged: (value) => onChanged(day.copyWith(isOpen: value)),
                ),
              ),
            ],
          ),
          // ── Shift rows ────────────────────────────────────────────────
          if (isOpen) ...[
            for (var i = 0; i < day.ranges.length; i++)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    _TimeChip(
                      value: day.ranges[i].open,
                      onTap: () => _pickTime(
                        context,
                        day.ranges[i].open,
                        (v) => onChanged(
                          day.updateRange(i, day.ranges[i].copyWith(open: v)),
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        '–',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    _TimeChip(
                      value: day.ranges[i].close,
                      onTap: () => _pickTime(
                        context,
                        day.ranges[i].close,
                        (v) => onChanged(
                          day.updateRange(i, day.ranges[i].copyWith(close: v)),
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (day.ranges.length > 1)
                      GestureDetector(
                        onTap: () => onChanged(day.removeRange(i)),
                        child: Icon(
                          Icons.close,
                          size: 16,
                          color: context.palette.textTertiary,
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () => onChanged(day.addRange()),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add, size: 14, color: AppColors.purple),
                  const SizedBox(width: 4),
                  Text(
                    'Agregar turno',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.purple,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 4),
              Text(
                error,
                style: const TextStyle(color: Colors.redAccent, fontSize: 12),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// Small coloured pill showing "Abierto" or "Cerrado".
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.isOpen});

  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    final color = isOpen
        ? const Color(0xFF22C55E)
        : context.palette.textTertiary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isOpen ? 'Abierto' : 'Cerrado',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Tappable time chip (e.g. "8:00").
class _TimeChip extends StatelessWidget {
  const _TimeChip({required this.value, required this.onTap});

  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: context.palette.purpleSurface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.purple.withValues(alpha: 0.4)),
        ),
        child: Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: context.palette.textPrimary,
          ),
        ),
      ),
    );
  }
}

// ── Location ─────────────────────────────────────────────────────────────
/// Address search (Places autocomplete + details, Geocoding on submit), a map
/// with a fixed center pin the user positions by panning (reverse-geocoded
/// into a short street address), and a "use my location" button.
class BusinessLocationPicker extends StatefulWidget {
  const BusinessLocationPicker({
    super.key,
    required this.addressController,
    required this.latitude,
    required this.longitude,
    required this.onAddressChanged,
    required this.onLocationChanged,
  });

  final TextEditingController addressController;
  final double? latitude;
  final double? longitude;
  final ValueChanged<String> onAddressChanged;
  final void Function(double latitude, double longitude) onLocationChanged;

  @override
  State<BusinessLocationPicker> createState() => _BusinessLocationPickerState();
}

class _BusinessLocationPickerState extends State<BusinessLocationPicker> {
  /// Fallback camera target when no point is chosen yet: Santa Cruz de la
  /// Sierra, Bolivia (matches the default +591 country code).
  static const LatLng _fallbackCenter = LatLng(-17.7834, -63.1821);

  static const double _pinSize = 44;

  /// The map lives inside a scrolling form; claiming gestures eagerly lets the
  /// user pan/zoom the map instead of scrolling the page.
  static final Set<Factory<OneSequenceGestureRecognizer>> _mapGestures = {
    Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
  };

  GoogleMapController? _mapController;
  late final PlaceSearchCubit _placeSearch;
  bool _locating = false;
  bool _resolvingAddress = false;

  /// Latest camera center; the fixed pin in the middle of the map marks it.
  LatLng? _cameraTarget;

  /// Set when the user touches the map, so only user pans (not programmatic
  /// camera moves or the initial load) commit a new location on idle.
  bool _userMovedMap = false;

  /// Bumped per reverse-geocode request so a slow, stale answer can't
  /// overwrite the address of a newer pin position.
  int _geocodeGeneration = 0;

  @override
  void initState() {
    super.initState();
    _placeSearch = PlaceSearchCubit(
      repository: context.read<PlaceSearchRepository>(),
    );
  }

  @override
  void dispose() {
    _placeSearch.close();
    _mapController?.dispose();
    super.dispose();
  }

  LatLng? get _point => (widget.latitude != null && widget.longitude != null)
      ? LatLng(widget.latitude!, widget.longitude!)
      : null;

  /// Programmatic move: the resulting camera idle must not re-geocode.
  void _moveCamera(LatLng point) {
    _userMovedMap = false;
    _mapController?.animateCamera(CameraUpdate.newLatLngZoom(point, 17));
  }

  void _setAddress(String address) {
    widget.addressController.text = address;
    widget.onAddressChanged(address);
  }

  /// The user stopped panning: the pin's position becomes the location and is
  /// reverse-geocoded into a short street address.
  void _onCameraIdle() {
    final target = _cameraTarget;
    if (!_userMovedMap || target == null) return;
    _userMovedMap = false;
    final current = _point;
    if (current != null &&
        (current.latitude - target.latitude).abs() < 1e-6 &&
        (current.longitude - target.longitude).abs() < 1e-6) {
      return;
    }
    _commitPoint(target);
  }

  /// Saves [point] and fills the address field with the street there
  /// (Geocoding API), e.g. "Calle Colombia 23".
  Future<void> _commitPoint(LatLng point) async {
    widget.onLocationChanged(point.latitude, point.longitude);
    final generation = ++_geocodeGeneration;
    setState(() => _resolvingAddress = true);
    try {
      final place = await _placeSearch.reverseGeocode(
        point.latitude,
        point.longitude,
      );
      if (!mounted || generation != _geocodeGeneration) return;
      if (place.address.isNotEmpty) _setAddress(place.address);
    } on BusinessRegistrationFailure catch (failure) {
      // Reverse geocoding is best-effort: the pin is already saved and the
      // user can still type the address by hand.
      debugPrint('Reverse geocoding failed: ${failure.message}');
    } finally {
      if (mounted && generation == _geocodeGeneration) {
        setState(() => _resolvingAddress = false);
      }
    }
  }

  void _onAddressTyped(String value) {
    widget.onAddressChanged(value);
    // Typing supersedes any in-flight reverse geocode of the pin.
    _geocodeGeneration++;
    if (_resolvingAddress) setState(() => _resolvingAddress = false);
    // Bias suggestions towards the pin, or the default city before one is set.
    _placeSearch.queryChanged(
      value,
      nearLatitude: widget.latitude ?? _fallbackCenter.latitude,
      nearLongitude: widget.longitude ?? _fallbackCenter.longitude,
    );
  }

  /// Autocomplete pick → Place Details: drops the pin on the place and keeps
  /// the short street address.
  Future<void> _selectSuggestion(PlaceSuggestion suggestion) async {
    FocusScope.of(context).unfocus();
    _geocodeGeneration++;
    _setAddress(suggestion.title);
    try {
      final place = await _placeSearch.select(suggestion);
      if (!mounted) return;
      widget.onLocationChanged(place.latitude, place.longitude);
      if (place.address.isNotEmpty) _setAddress(place.address);
      _moveCamera(LatLng(place.latitude, place.longitude));
    } on BusinessRegistrationFailure catch (failure) {
      debugPrint('Place details failed: ${failure.message}');
      if (mounted) _showMessage('No pudimos ubicar esa dirección.');
    }
  }

  Future<void> _useCurrentLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _showMessage('Activa la ubicación del dispositivo para continuar.');
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showMessage('Necesitamos permiso de ubicación para localizarte.');
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;
      final point = LatLng(position.latitude, position.longitude);
      _moveCamera(point);
      await _commitPoint(point);
    } catch (_) {
      _showMessage('No pudimos obtener tu ubicación. Inténtalo de nuevo.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  /// Keyboard "search" → Geocoding API forward lookup of the typed text.
  Future<void> _searchAddress(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    _geocodeGeneration++;
    try {
      final place = await _placeSearch.geocodeAddress(trimmed);
      if (!mounted) return;
      if (place == null) {
        _showMessage('No encontramos esa dirección.');
        return;
      }
      widget.onLocationChanged(place.latitude, place.longitude);
      if (place.address.isNotEmpty) _setAddress(place.address);
      _moveCamera(LatLng(place.latitude, place.longitude));
    } on BusinessRegistrationFailure catch (failure) {
      debugPrint('Geocoding failed: ${failure.message}');
      if (mounted) _showMessage('No encontramos esa dirección.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final point = _point;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WizardTextField(
          controller: widget.addressController,
          hintText: 'Ej. Calle Colombia 23 o Av. Montes 48',
          prefixIcon: Icon(Icons.search, color: context.palette.textTertiary),
          textInputAction: TextInputAction.search,
          onChanged: _onAddressTyped,
          onSubmitted: _searchAddress,
        ),
        BlocBuilder<PlaceSearchCubit, PlaceSearchState>(
          bloc: _placeSearch,
          builder: (context, state) =>
              _PlaceSuggestionList(state: state, onSelected: _selectSuggestion),
        ),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 280,
            child: Stack(
              children: [
                Listener(
                  // Any touch on the map marks the next camera idle as a
                  // user-chosen position (tap, pan or pinch).
                  onPointerDown: (_) => _userMovedMap = true,
                  child: GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: point ?? _fallbackCenter,
                      zoom: point != null ? 17 : 13,
                    ),
                    onMapCreated: (controller) => _mapController = controller,
                    onCameraMove: (position) => _cameraTarget = position.target,
                    onCameraIdle: _onCameraIdle,
                    // A tap re-centers the map there; the idle that follows
                    // commits it like a pan.
                    onTap: (tapped) => _mapController?.animateCamera(
                      CameraUpdate.newLatLng(tapped),
                    ),
                    gestureRecognizers: _mapGestures,
                    myLocationButtonEnabled: false,
                    mapToolbarEnabled: false,
                    zoomControlsEnabled: false,
                  ),
                ),
                // Fixed pin: its tip sits exactly on the map center.
                const IgnorePointer(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: _pinSize),
                      child: Icon(
                        Icons.location_on,
                        size: _pinSize,
                        color: AppColors.purple,
                        shadows: [Shadow(color: Colors.black26, blurRadius: 6)],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  right: 10,
                  child: IgnorePointer(
                    child: Center(
                      child: _MapHint(
                        loading: _resolvingAddress,
                        hasPoint: point != null,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _locating ? null : _useCurrentLocation,
          style: OutlinedButton.styleFrom(
            foregroundColor: context.palette.textSecondary,
            side: BorderSide(color: context.palette.neutralBorder),
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          ),
          icon: _locating
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.purple,
                  ),
                )
              : const Icon(Icons.my_location, color: AppColors.purple),
          label: Text(
            _locating ? 'Obteniendo ubicación…' : 'Usar mi ubicación actual',
          ),
        ),
      ],
    );
  }
}

/// Floating hint over the map: how to place the pin, or a spinner while the
/// pin's street address is being looked up.
class _MapHint extends StatelessWidget {
  const _MapHint({required this.loading, required this.hasPoint});

  final bool loading;
  final bool hasPoint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: context.palette.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (loading)
            const SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.purple,
              ),
            )
          else
            const Icon(Icons.open_with, size: 14, color: AppColors.purple),
          const SizedBox(width: 6),
          Text(
            loading
                ? 'Buscando dirección…'
                : hasPoint
                ? 'Mueve el mapa para ajustar el pin'
                : 'Mueve el mapa para ubicar tu negocio',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.palette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Suggestions shown under the address field while the user types.
class _PlaceSuggestionList extends StatelessWidget {
  const _PlaceSuggestionList({required this.state, required this.onSelected});

  final PlaceSearchState state;
  final ValueChanged<PlaceSuggestion> onSelected;

  @override
  Widget build(BuildContext context) {
    if (state.suggestions.isEmpty) {
      return state.isLoading
          ? const Padding(
              padding: EdgeInsets.only(top: 8),
              child: LinearProgressIndicator(
                minHeight: 2,
                color: AppColors.purple,
              ),
            )
          : const SizedBox.shrink();
    }
    return Container(
      margin: const EdgeInsets.only(top: 8),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.palette.neutralBorder),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (final suggestion in state.suggestions)
              ListTile(
                dense: true,
                leading: const Icon(
                  Icons.location_on_outlined,
                  color: AppColors.purple,
                ),
                title: Text(
                  suggestion.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: context.palette.textPrimary,
                  ),
                ),
                subtitle: suggestion.subtitle.isEmpty
                    ? null
                    : Text(
                        suggestion.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: context.palette.textSecondary),
                      ),
                onTap: () => onSelected(suggestion),
              ),
          ],
        ),
      ),
    );
  }
}
