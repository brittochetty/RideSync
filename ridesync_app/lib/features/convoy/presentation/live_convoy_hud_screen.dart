import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/convoy_repository.dart';
import 'live_hud_controller.dart';

/// Full-screen In-Ride Cockpit HUD with Dark Asphalt Map, CAT Yellow road route,
/// turn-by-turn navigation banner, hybrid live tracking, Family Watch link, and 1-tap reactions.
class LiveConvoyHudScreen extends ConsumerStatefulWidget {
  final ConvoyRide ride;

  const LiveConvoyHudScreen({super.key, required this.ride});

  @override
  ConsumerState<LiveConvoyHudScreen> createState() =>
      _LiveConvoyHudScreenState();
}

class _LiveConvoyHudScreenState extends ConsumerState<LiveConvoyHudScreen> {
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final user = ref.read(authProvider).user ?? {};
      final userId = (user['id'] ?? user['_id'] ?? '').toString();
      final userName = (user['name'] ?? 'Rider').toString();
      final isLeader = widget.ride.createdBy == userId;

      ref.read(liveHudProvider.notifier).start(
            ride: widget.ride,
            userId: userId,
            userName: userName,
            userRole: isLeader ? 'leader' : 'member',
          );
    });
  }

  void _copyFamilyWatchLink() {
    final base = Uri.base;
    final watchUrl =
        '${base.origin}${base.path}?watch=${widget.ride.rideCode}';
    Clipboard.setData(ClipboardData(text: watchUrl));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Family Watch link copied! (${widget.ride.rideCode})'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hud = ref.watch(liveHudProvider);
    final center = LatLng(
      hud.myLatitude ?? 19.1860,
      hud.myLongitude ?? 72.8484,
    );

    final routePoints = hud.routePlan?.coordinates
            .map((c) => LatLng(c.latitude, c.longitude))
            .toList() ??
        [];

    final markers = <Marker>[
      if (hud.myLatitude != null && hud.myLongitude != null)
        Marker(
          point: LatLng(hud.myLatitude!, hud.myLongitude!),
          width: 46,
          height: 46,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary,
              border: Border.all(color: Colors.black, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.6),
                  blurRadius: 12,
                ),
              ],
            ),
            child: const Icon(Icons.navigation_rounded,
                color: Colors.black, size: 22),
          ),
        ),
      if (widget.ride.hasDestinationCoordinates)
        Marker(
          point:
              LatLng(widget.ride.destinationLat, widget.ride.destinationLng),
          width: 44,
          height: 44,
          child: const Icon(Icons.flag_circle_rounded,
              color: AppColors.danger, size: 38),
        ),
      ...hud.riderLocations.values.map(
        (r) => Marker(
          point: LatLng(r.latitude, r.longitude),
          width: 90,
          height: 54,
          child: Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: r.role == 'leader'
                        ? AppColors.primary
                        : AppColors.success,
                  ),
                ),
                child: Text(
                  r.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Icon(
                Icons.two_wheeler_rounded,
                color: r.role == 'leader'
                    ? AppColors.primary
                    : AppColors.success,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    ];

    final activeStep = hud.activeStep;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // 1. DARK ASPHALT LIVE MAP + CAT YELLOW ROAD POLYLINE
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: center,
              initialZoom: 13.5,
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.ridesync.ridesync_app',
              ),
              if (routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: routePoints,
                      color: AppColors.primary,
                      strokeWidth: 5.5,
                    ),
                  ],
                ),
              MarkerLayer(markers: markers),
            ],
          ),

          // 2. TOP FLOATING TURN-BY-TURN & CONVOY BAR
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Turn-by-Turn Navigation Banner (when destination coordinates exist)
                  if (activeStep != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.4),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.turn_right_rounded,
                              color: Colors.black, size: 30),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  activeStep.instruction,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.black,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                  ),
                                ),
                                if (hud.routePlan != null)
                                  Text(
                                    '${hud.routePlan!.totalDistanceKm} km • ~${hud.routePlan!.estimatedDurationMinutes} min total',
                                    style: const TextStyle(
                                      color: Colors.black87,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],

                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.background.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: const Icon(Icons.arrow_back_ios_new_rounded,
                              color: AppColors.primary, size: 20),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${widget.ride.title} • #${widget.ride.rideCode}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                'To: ${widget.ride.destinationName}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: (hud.isSocketConnected
                                    ? AppColors.success
                                    : AppColors.warning)
                                .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${hud.onlineCount} ${hud.isSocketConnected ? "WS" : "SYNC"}',
                            style: TextStyle(
                              color: hud.isSocketConnected
                                  ? AppColors.success
                                  : AppColors.warning,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: 'Share Family Watch Link',
                          icon: const Icon(Icons.family_restroom_rounded,
                              color: AppColors.primary),
                          onPressed: _copyFamilyWatchLink,
                        ),
                      ],
                    ),
                  ),

                  // Straggler Alert Banner
                  if (hud.stragglerAlert != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.danger,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded,
                              color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'STRAGGLER ALERT: ${hud.stragglerAlert}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Latest Rider Reaction Toast
                  if (hud.latestReaction != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${hud.latestReaction!.name}: ${hud.latestReaction!.reaction}',
                        style: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // 3. BOTTOM GLOVE-FRIENDLY HUD & 1-TAP REACTIONS
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              child: Container(
                margin: const EdgeInsets.all(14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              hud.mySpeedKmh.toStringAsFixed(0),
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 32,
                                fontWeight: FontWeight.w900,
                                height: 1,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Padding(
                              padding: EdgeInsets.only(bottom: 4),
                              child: Text(
                                'km/h',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          tooltip: 'Center on Me',
                          onPressed: () => _mapController.move(center, 15),
                          icon: const Icon(Icons.my_location_rounded,
                              color: AppColors.primary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _reactionBtn(
                          label: "I'm Fine",
                          icon: Icons.thumb_up_rounded,
                          color: AppColors.success,
                          onTap: () => ref
                              .read(liveHudProvider.notifier)
                              .sendReaction("I'm Fine 👍"),
                        ),
                        const SizedBox(width: 8),
                        _reactionBtn(
                          label: 'Fuel',
                          icon: Icons.local_gas_station_rounded,
                          color: AppColors.primary,
                          onTap: () => ref
                              .read(liveHudProvider.notifier)
                              .sendReaction('Need Fuel ⛽'),
                        ),
                        const SizedBox(width: 8),
                        _reactionBtn(
                          label: 'Stop',
                          icon: Icons.pan_tool_rounded,
                          color: AppColors.warning,
                          onTap: () => ref
                              .read(liveHudProvider.notifier)
                              .sendReaction('Stopping Ahead ✋'),
                        ),
                        const SizedBox(width: 8),
                        _reactionBtn(
                          label: 'Help',
                          icon: Icons.sos_rounded,
                          color: AppColors.danger,
                          onTap: () => ref
                              .read(liveHudProvider.notifier)
                              .sendReaction('Breakdown / Need Help 🆘'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reactionBtn({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
