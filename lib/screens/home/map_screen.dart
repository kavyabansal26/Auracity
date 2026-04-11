import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../services/location_service.dart';
import '../../services/firestore_service.dart';
import '../../models/issue_model.dart';
import '../../theme.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final Completer<GoogleMapController> _controller = Completer();
  CameraPosition _initialPosition = const CameraPosition(
    target: LatLng(37.7749, -122.4194), // Default to SF
    zoom: 14.4746,
    tilt: 45.0, // 2.5D look
  );

  Position? _currentPosition;
  Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _determinePosition();
  }

  Future<void> _determinePosition() async {
    try {
      Position pos = await LocationService.getCurrentLocation();
      setState(() {
        _currentPosition = pos;
        _initialPosition = CameraPosition(
          target: LatLng(pos.latitude, pos.longitude),
          zoom: 16.0,
          tilt: 60.0, // 2.5D building extrusion perspective
        );
      });
      final GoogleMapController controller = await _controller.future;
      controller.animateCamera(CameraUpdate.newCameraPosition(_initialPosition));
    } catch (e) {
      debugPrint("Error getting location: \$e");
    }
  }

  void _onMapCreated(GoogleMapController controller) {
    _controller.complete(controller);
    // Custom dark mode map styling could be set here.
  }

  BitmapDescriptor _getMarkerColor(String priority) {
    if (priority == 'critical' || priority == 'major') {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
    } else {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow);
    }
  }

  void _buildMarkers(List<Issue> issues) {
    Set<Marker> newMarkers = {};
    for (var issue in issues) {
      if (issue.status == 'resolved') continue;
      newMarkers.add(Marker(
        markerId: MarkerId(issue.id),
        position: LatLng(issue.latitude, issue.longitude),
        icon: _getMarkerColor(issue.priority),
        onTap: () => _showIssueDetailsBottomSheet(issue),
      ));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _markers = newMarkers;
        });
      }
    });
  }

  void _showIssueDetailsBottomSheet(Issue issue) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor.withOpacity(0.95), // Glassmorphism-ish
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20)
            ],
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(issue.title.isEmpty ? issue.department : issue.title, 
                   style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 24)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: issue.priority == 'minor' ? AppTheme.minorIssueColor : AppTheme.majorIssueColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      issue.priority.toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('♥️ \${issue.upvotes} Upvotes', style: TextStyle(color: Colors.white70)),
                ],
              ),
              const SizedBox(height: 16),
              Text(issue.description, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    context.read<FirestoreService>().upvoteIssue(issue.id);
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Upvoted!')));
                  },
                  icon: const Icon(Icons.favorite),
                  label: const Text('Upvote Issue'),
                ),
              )
            ],
          ),
        ).animate().slideY(begin: 1, end: 0, duration: 400.ms, curve: Curves.easeOutQuart);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          StreamBuilder<List<Issue>>(
            stream: context.read<FirestoreService>().getLiveIssues(),
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                _buildMarkers(snapshot.data!);
              }
              return GoogleMap(
                mapType: MapType.normal,
                initialCameraPosition: _initialPosition,
                onMapCreated: _onMapCreated,
                markers: _markers,
                myLocationEnabled: true,
                myLocationButtonEnabled: false,
                compassEnabled: true,
                mapToolbarEnabled: false,
              );
            },
          ),
          
          // Custom Header
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceColor.withOpacity(0.85),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: const Text('Auracity', style: TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 1.2
                    )),
                  ).animate().fadeIn(duration: 800.ms).slideY(begin: -0.5, end: 0),
                ],
              ),
            ),
          )
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (_currentPosition != null) {
            context.push('/report', extra: {
              'lat': _currentPosition!.latitude,
              'lng': _currentPosition!.longitude,
            });
          } else {
             ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Waiting for location...')));
          }
        },
        icon: const Icon(Icons.add_a_photo),
        label: const Text('Report Issue'),
      ).animate().scale(delay: 500.ms, duration: 400.ms),
    );
  }
}
