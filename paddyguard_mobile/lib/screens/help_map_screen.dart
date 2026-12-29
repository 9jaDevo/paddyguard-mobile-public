import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme.dart';
import '../data/help_center_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/help_center.dart';
import '../services/location_service.dart';
import '../widgets/ui.dart';

/// Centre of Anuradhapura District — the pilot coverage area.
const _districtCentre = LatLng(8.36, 80.48);

/// Beyond this distance to the nearest centre the farmer is treated as
/// being outside the pilot district.
const _outsideDistrictMetres = 60000.0;

enum _Filter { all, asc, doa, dealer }

/// Help tab: map and list of Agrarian Service Centres, DOA offices and
/// agro dealers. Finds the farmer's location (GPS, works offline), sorts
/// the list by distance and highlights the nearest centre.
class HelpScreen extends StatefulWidget {
  final VoidCallback onBack;

  const HelpScreen({super.key, required this.onBack});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final _mapController = MapController();
  late final LocationService _location;
  List<HelpCenter>? _centers;
  bool _loadFailed = false;
  bool _mapReady = false;

  HelpCenter? _selected;
  _Filter _filter = _Filter.all;

  LatLng? _me;
  double? _accuracy;
  LocationProblem? _problem;
  bool _locating = false;
  bool _fitted = false;

  @override
  void initState() {
    super.initState();
    _location = context.read<LocationService>();
    context.read<HelpCenterRepository>().all().then(
      (c) {
        if (!mounted) return;
        setState(() => _centers = c);
        _fitToNearest();
      },
      onError: (_) {
        if (mounted) setState(() => _loadFailed = true);
      },
    );
    _locate();
  }

  // ---------------------------------------------------------------- location

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _problem = null;
    });
    // An old fix sorts the list straight away; the fresh fix replaces it.
    final last = await _location.lastKnown();
    if (!mounted) return;
    if (last != null && _me == null) {
      setState(() => _me = last);
      _fitToNearest();
    }
    final r = await _location.current();
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (r.ok) {
        _me = r.point;
        _accuracy = r.accuracy;
        _fitted = false;
      } else if (_me == null) {
        _problem = r.problem;
      }
    });
    _fitToNearest();
  }

  Future<void> _fixProblem() async {
    switch (_problem) {
      case LocationProblem.serviceOff:
        await _location.openLocationSettings();
      case LocationProblem.deniedForever:
        await _location.openAppSettings();
      default:
        break;
    }
    await _locate();
  }

  double? _distanceTo(HelpCenter c) => (_me == null || !c.hasLocation)
      ? null
      : LocationService.distance(_me!, LatLng(c.latitude!, c.longitude!));

  /// Centres for the current filter, nearest first. Places without a GPS
  /// point go last, in name order.
  List<HelpCenter> _sorted(List<HelpCenter> all) {
    final shown = all.where(_matches).toList();
    if (_me == null) return shown;
    shown.sort((a, b) {
      final da = _distanceTo(a), db = _distanceTo(b);
      if (da == null && db == null) return a.nameEn.compareTo(b.nameEn);
      if (da == null) return 1;
      if (db == null) return -1;
      return da.compareTo(db);
    });
    return shown;
  }

  HelpCenter? _nearest(List<HelpCenter> sorted) =>
      sorted.where((c) => _distanceTo(c) != null).firstOrNull;

  bool get _outsideDistrict {
    final n = _centers == null ? null : _nearest(_sorted(_centers!));
    final d = n == null ? null : _distanceTo(n);
    return d != null && d > _outsideDistrictMetres;
  }

  /// Zooms the map to show the farmer and the nearest centre together.
  void _fitToNearest() {
    if (!_mapReady || _fitted || _me == null || _centers == null) return;
    if (_outsideDistrict) return; // keep the district view
    final n = _nearest(_sorted(_centers!));
    if (n == null) return;
    _fitted = true;
    _mapController.fitCamera(CameraFit.coordinates(
      coordinates: [_me!, LatLng(n.latitude!, n.longitude!)],
      padding: const EdgeInsets.fromLTRB(48, 56, 48, 40),
      maxZoom: 14,
    ));
  }

  void _showMe() {
    if (_me == null) {
      _locate();
      return;
    }
    _mapController.move(_me!, 14);
  }

  // ------------------------------------------------------------------ select

  void _select(HelpCenter c) {
    setState(() => _selected = c);
    if (c.hasLocation) {
      _mapController.move(LatLng(c.latitude!, c.longitude!), 13);
    }
  }

  bool _matches(HelpCenter c) => switch (_filter) {
        _Filter.all => true,
        _Filter.asc => c.type == 'asc',
        _Filter.doa => c.type == 'doa',
        _Filter.dealer => c.type != 'asc' && c.type != 'doa',
      };

  // ------------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // The map takes about a third of the screen, whatever the phone.
    final mapHeight =
        (MediaQuery.sizeOf(context).height * 0.3).clamp(170.0, 320.0);

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TopBar(title: t.helpTitle, onBack: widget.onBack),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: StatusChip(t.pilotArea, icon: Icons.location_on),
            ),
          ),
          Expanded(child: _body(t, mapHeight)),
        ],
      ),
    );
  }

  Widget _body(AppLocalizations t, double mapHeight) {
    if (_loadFailed) return Center(child: Text(t.errorGeneric));
    final all = _centers;
    if (all == null) return const Center(child: CircularProgressIndicator());

    final shown = _sorted(all);
    final nearest = _nearest(shown);
    final hasUnverified = all.any((c) => !c.verified);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: mapHeight, child: _map(t, all)),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              for (final (f, label) in [
                (_Filter.all, t.filterAll),
                (_Filter.asc, t.filterCentres),
                (_Filter.doa, t.filterDoa),
                (_Filter.dealer, t.filterDealers),
              ]) ...[
                _FilterChip(
                  label: label,
                  selected: f == _filter,
                  onTap: () => setState(() => _filter = f),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              ..._locationStatus(t),
              if (hasUnverified) ...[
                InfoBanner(t.helpSampleNotice),
                const SizedBox(height: 10),
              ],
              if (shown.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(t.noCentres,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted)),
                ),
              for (final c in shown) ...[
                _CenterCard(
                  center: c,
                  selected: c == _selected,
                  nearest: c == nearest,
                  distance: _distanceTo(c),
                  onTap: () => _select(c),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// Banner above the list: finding location, a problem to fix, or a note
  /// that the farmer is outside the pilot district.
  List<Widget> _locationStatus(AppLocalizations t) {
    Widget? w;
    if (_locating && _me == null) {
      w = Row(
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(t.findingLocation,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted)),
          ),
        ],
      );
    } else if (_problem != null) {
      final (msg, action) = switch (_problem!) {
        LocationProblem.serviceOff => (t.locationOffMsg, t.turnOnLocation),
        LocationProblem.denied => (t.locationDeniedMsg, t.allowLocation),
        LocationProblem.deniedForever => (t.locationDeniedMsg, t.openSettings),
        LocationProblem.failed => (t.locationFailedMsg, t.tryAgain),
      };
      w = _LocationBanner(message: msg, action: action, onAction: _fixProblem);
    } else if (_outsideDistrict) {
      w = InfoBanner(t.outsideDistrict,
          tone: Tone.blue, icon: Icons.info_outline_rounded);
    }
    return w == null ? const [] : [w, const SizedBox(height: 10)];
  }

  Widget _map(AppLocalizations t, List<HelpCenter> centers) => Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _districtCentre,
              initialZoom: 9,
              minZoom: 6,
              maxZoom: 18,
              // Shown where no map tile is saved yet (e.g. offline).
              backgroundColor: AppColors.track,
              onMapReady: () {
                _mapReady = true;
                _fitToNearest();
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'lk.ac.rjt.paddyguard_mobile',
                // Tiles you have viewed are kept on the phone by
                // flutter_map's built-in cache, so they still show offline.
                // (OSM's tile policy forbids pre-downloading whole areas.)
                // Darkened map tiles in the dark theme.
                tileBuilder: AppColors.isDark ? darkModeTileBuilder : null,
              ),
              if (_me != null && _accuracy != null && _accuracy! < 2000)
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: _me!,
                      radius: _accuracy!,
                      useRadiusInMeter: true,
                      color: AppColors.blue.withValues(alpha: 0.12),
                      borderColor: AppColors.blue.withValues(alpha: 0.35),
                      borderStrokeWidth: 1,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  for (final c in centers.where((c) => c.hasLocation))
                    Marker(
                      point: LatLng(c.latitude!, c.longitude!),
                      width: 40,
                      height: 40,
                      alignment: Alignment.topCenter,
                      child: GestureDetector(
                        onTap: () => _select(c),
                        // Approximate points are drawn faded, so the farmer
                        // knows the pin marks the town, not the office door.
                        child: Opacity(
                          opacity:
                              c.approxLocation && c != _selected ? 0.6 : 1,
                          child: Icon(
                            Icons.location_on,
                            size: 40,
                            color: c == _selected
                                ? AppColors.red
                                : _toneFor(c).fg,
                          ),
                        ),
                      ),
                    ),
                  if (_me != null)
                    Marker(
                      point: _me!,
                      width: 24,
                      height: 24,
                      child: const _MeDot(),
                    ),
                ],
              ),
              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution(
                    'OpenStreetMap contributors',
                    onTap: () => launchUrl(
                      Uri.parse('https://openstreetmap.org/copyright'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            right: 10,
            top: 10,
            child: Material(
              color: AppColors.card,
              shape: const CircleBorder(),
              elevation: 3,
              clipBehavior: Clip.antiAlias,
              child: IconButton(
                tooltip: t.myLocation,
                onPressed: _showMe,
                icon: _locating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Icon(
                        _me == null
                            ? Icons.location_searching_rounded
                            : Icons.my_location_rounded,
                        color: AppColors.blue,
                      ),
              ),
            ),
          ),
        ],
      );
}

Tone _toneFor(HelpCenter c) => switch (c.type) {
      'asc' => Tone.green,
      'doa' => Tone.blue,
      _ => Tone.gold,
    };

/// "3.2 km" / "850 m", with "~" when the centre's point is approximate.
String _formatDistance(AppLocalizations t, double metres, bool approx) {
  final s = metres < 1000
      ? t.distanceM((metres / 10).round() * 10)
      : t.distanceKm(
          metres < 10000
              ? (metres / 1000).toStringAsFixed(1)
              : (metres / 1000).round().toString(),
        );
  return approx ? '~$s' : s;
}

class _MeDot extends StatelessWidget {
  const _MeDot();

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppColors.blue,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [
            BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 1)),
          ],
        ),
      );
}

class _LocationBanner extends StatelessWidget {
  final String message;
  final String action;
  final VoidCallback onAction;

  const _LocationBanner({
    required this.message,
    required this.action,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        decoration: BoxDecoration(
          color: AppColors.blueSoft,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Row(
          children: [
            Icon(Icons.location_off_outlined,
                size: 20, color: AppColors.blue),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                  color: AppColors.blue,
                ),
              ),
            ),
            const SizedBox(width: 6),
            TextButton(
              onPressed: onAction,
              child: Text(action,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.primary : AppColors.card,
        clipBehavior: Clip.antiAlias,
        shape: StadiumBorder(
          side: BorderSide(
              color: selected ? AppColors.primary : AppColors.line),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.ink,
              ),
            ),
          ),
        ),
      );
}

class _CenterCard extends StatelessWidget {
  final HelpCenter center;
  final bool selected;
  final bool nearest;
  final double? distance;
  final VoidCallback onTap;

  const _CenterCard({
    required this.center,
    required this.selected,
    required this.nearest,
    required this.distance,
    required this.onTap,
  });

  Future<void> _call(BuildContext context, String phone) async {
    final t = AppLocalizations.of(context);
    final ok = await showPgConfirm(
      context,
      icon: Icons.phone_outlined,
      title: t.callTitle,
      body: '${t.callBody}\n$phone',
      cancel: t.cancel,
      confirm: t.callAction,
    );
    if (ok) await launchUrl(Uri(scheme: 'tel', path: phone));
  }

  Future<void> _directions(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final ok = await showPgConfirm(
      context,
      icon: Icons.near_me_outlined,
      title: t.directionsTitle,
      body: t.directionsBody,
      cancel: t.cancel,
      confirm: t.openAction,
    );
    if (!ok) return;
    // Exact point: route straight to it. Approximate or missing point: let
    // Google Maps find the office itself by name, which is more accurate
    // than routing to the town centre.
    final exact = center.hasLocation && !center.approxLocation;
    final uri = exact
        ? Uri.https('www.google.com', '/maps/dir/', {
            'api': '1',
            'destination': '${center.latitude},${center.longitude}',
          })
        : Uri.https('www.google.com', '/maps/search/', {
            'api': '1',
            'query': [
              center.nameEn,
              center.address,
              'Sri Lanka',
            ].whereType<String>().join(', '),
          });
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final phone = center.phone;
    final tone = _toneFor(center);
    final (icon, kind) = switch (center.type) {
      'asc' => (Icons.agriculture_outlined, t.kindAsc),
      'doa' => (Icons.account_balance_outlined, t.kindDoa),
      _ => (Icons.storefront_outlined, t.kindDealer),
    };
    final dist = distance == null
        ? null
        : _formatDistance(t, distance!, center.approxLocation);

    final card = PgCard(
      padding: const EdgeInsets.all(12),
      color: selected || nearest ? AppColors.primarySoft : AppColors.card,
      onTap: onTap,
      child: Row(
        children: [
          IconBox.tone(icon, tone, size: 40, iconSize: 20, radius: 12),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (nearest)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: StatusChip(t.nearestToYou, icon: Icons.near_me),
                  ),
                Text(center.nameFor(lang),
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
                Text(
                  center.address == null ? kind : '$kind · ${center.address}',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                if (dist != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      dist,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary),
                    ),
                  ),
                if (center.approxLocation)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      center.hasLocation ? t.approxLocation : t.noMapLocation,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.amberText),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          if (phone != null && phone.isNotEmpty) ...[
            _RoundButton(
              icon: Icons.phone_outlined,
              filled: true,
              tooltip: t.call,
              onTap: () => _call(context, phone),
            ),
            const SizedBox(width: 8),
          ],
          _RoundButton(
            icon: Icons.near_me_outlined,
            filled: nearest && (phone == null || phone.isEmpty),
            tooltip: t.directions,
            onTap: () => _directions(context),
          ),
        ],
      ),
    );

    if (!nearest) return card;
    // The nearest centre gets a green outline so it stands out.
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.primary, width: 2),
      ),
      child: card,
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final bool filled;
  final String tooltip;
  final VoidCallback onTap;

  const _RoundButton({
    required this.icon,
    required this.filled,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          color: filled ? AppColors.primary : AppColors.card,
          shape: CircleBorder(
            side: filled
                ? BorderSide.none
                : BorderSide(color: AppColors.primary, width: 2),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(icon,
                  size: 20,
                  color: filled ? Colors.white : AppColors.primary),
            ),
          ),
        ),
      );
}
