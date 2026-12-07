import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../../core/config/store_config.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _controller = MapController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Nuestra ubicación')),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _controller,
            options: const MapOptions(
              initialCenter: kStoreLocation,
              initialZoom: 15,
              minZoom: 3,
              maxZoom: 18,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: kAppPackageName,
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: kStoreLocation,
                    width: 56,
                    height: 56,
                    alignment: Alignment.topCenter,
                    child: Icon(
                      Icons.location_on,
                      size: 48,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
              // ignore: deprecated_member_use
              const SimpleAttributionWidget(
                source: Text('© OpenStreetMap contributors'),
              ),
            ],
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                child: Card(
                  child: ListTile(
                    leading: Icon(Icons.storefront,
                        color: theme.colorScheme.primary),
                    title: const Text(kStoreName),
                    subtitle: const Text('$kStoreAddress\n$kStoreHours'),
                    isThreeLine: true,
                    trailing: IconButton(
                      tooltip: 'Centrar mapa',
                      icon: const Icon(Icons.my_location),
                      onPressed: () => _controller.move(kStoreLocation, 15),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}