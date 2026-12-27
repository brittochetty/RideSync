import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../domain/convoy_repository.dart';
import 'live_hud_controller.dart';

/// Zero-login Family Watch screen accessible via `?watch=RIDECODE`.
/// Streams live convoy positions via Socket.IO without requiring authentication.
class FamilyWatchScreen extends ConsumerStatefulWidget {
  final String rideCode;
  final VoidCallback? onExitWatch;

  const FamilyWatchScreen({
    super.key,
    required this.rideCode,
    this.onExitWatch,
  });

  @override
  ConsumerState<FamilyWatchScreen> createState() => _FamilyWatchScreenState();
}

class _FamilyWatchScreenState extends ConsumerState<FamilyWatchScreen> {
  ConvoyRide? _ride;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadWatchRide();
  }

  Future<void> _loadWatchRide() async {
    try {
      final client = ref.read(apiClientProvider);
      final res = await client.dio
          .get('/rides/watch/${widget.rideCode.trim().toUpperCase()}');
      final ride = ConvoyRide.fromJson(res.data as Map<String, dynamic>);

      if (!mounted) return;
      setState(() {
        _ride = ride;
        _loading = false;
      });

      await ref.read(liveHudProvider.notifier).start(
            ride: ride,
            userId: 'family_viewer',
            userName: 'Family',
            userRole: 'viewer',
            watchOnly: true,
          );
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiClient.mapDioError(e).message;
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hud = ref.watch(liveHudProvider);

    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    if (_error != null || _ride == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.location_off_rounded,
                    color: AppColors.danger, size: 48),
                const SizedBox(height: 12),
                Text(
                  _error ?? 'Convoy not found',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
                if (widget.onExitWatch != null) ...[
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: widget.onExitWatch,
                    child: const Text('OPEN RIDESYNC LOGIN'),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    final firstLive = hud.riderLocations.values.isNotEmpty
        ? hud.riderLocations.values.first
        : null;
    final center = LatLng(
      firstLive?.latitude ?? 19.1860,
      firstLive?.longitude ?? 72.8484,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Family Watch • #${_ride!.rideCode}'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Text(
                '${hud.onlineCount} LIVE',
                style: const TextStyle(
                  color: AppColors.success,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(initialCenter: center, initialZoom: 13),
            children: [
              TileLayer(
                urlTemplate:
                    'https://basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.ridesync.ridesync_app',
              ),
              MarkerLayer(
                markers: hud.riderLocations.values
                    .map(
                      (r) => Marker(
                        point: LatLng(r.latitude, r.longitude),
                        width: 90,
                        height: 54,
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.cardSurface,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: AppColors.primary),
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
                            const Icon(Icons.two_wheeler_rounded,
                                color: AppColors.primary, size: 24),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _ride!.title,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Destination: ${_ride!.destinationName} • Status: ${_ride!.status.toUpperCase()}',
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
