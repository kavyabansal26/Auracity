import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'dart:math' as math;
import '../../services/location_service.dart';
import '../../services/firestore_service.dart';
import '../../models/issue_model.dart';
import '../../theme.dart';
import '../../services/auth_service.dart';

class IssueClusterData {
  final LatLng latLng;
  final String emoji;
  final int count;
  final Issue issue;
  IssueClusterData({required this.latLng, required this.emoji, required this.count, required this.issue});
}

class ClusterRenderData {
  final Offset point;
  final String emoji;
  final int count;
  ClusterRenderData({required this.point, required this.emoji, required this.count});
}

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final Completer<GoogleMapController> _controller = Completer();
  final GlobalKey _mapKey = GlobalKey(); 
  
  static Position? _cachedPosition;
  
  CameraPosition _initialPosition = const CameraPosition(
    target: LatLng(37.7749, -122.4194),
    zoom: 18.0,
    tilt: 75.0,
  );

  Position? _currentPosition;
  bool _isLocating = true;
  Set<Marker> _markers = {};
  
  List<Issue> _rawIssues = [];
  double _currentZoom = 18.0;
  
  List<IssueClusterData> _currentClusters = [];
  List<ClusterRenderData> _renderPoints = [];
  
  bool _isDisposed = false;
  bool _isUpdating = false;
  DateTime _lastUpdate = DateTime.now();

  StreamSubscription? _issueSubscription;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    if (_cachedPosition != null) {
      _currentPosition = _cachedPosition;
      _initialPosition = CameraPosition(
        target: LatLng(_cachedPosition!.latitude, _cachedPosition!.longitude), 
        zoom: 18.0, 
        tilt: 75.0
      );
      _isLocating = false;
    } else {
      _isLocating = true;
    }
    _determinePosition();
    _issueSubscription = context.read<FirestoreService>().getLiveIssues().listen((issues) {
      if (!_isDisposed && mounted) {
        _rawIssues = issues;
        _buildMarkers();
        setState(() => _isLoading = false);
      }
    });
  }

  @override
  void dispose() {
    _isDisposed = true;
    _issueSubscription?.cancel();
    _markers.clear();
    super.dispose();
  }

  Future<void> _updateParticlePositions({bool forced = false}) async {
    if (_isDisposed || !mounted || !_controller.isCompleted || _isUpdating) return;
    
    final now = DateTime.now();
    if (!forced && now.difference(_lastUpdate).inMilliseconds < 150) return;

    _isUpdating = true;
    _lastUpdate = now;

    try {
      final controller = await _controller.future;
      if (_isDisposed || !mounted) {
        _isUpdating = false;
        return;
      }
      
      List<ClusterRenderData> pts = [];
      
      for (var c in _currentClusters) {
        if (_isDisposed || !mounted) break;
        final screenCoord = await controller.getScreenCoordinate(c.latLng);
        pts.add(ClusterRenderData(
          point: Offset(screenCoord.x.toDouble(), screenCoord.y.toDouble()), 
          emoji: c.emoji, 
          count: c.count
        ));
      }
      
      if (mounted && !_isDisposed) {
        setState(() {
          _renderPoints = pts;
        });
      }
    } catch (e) {
      debugPrint("Particle update suppressed to protect Web Engine.");
    } finally {
      if (!_isDisposed) {
         _isUpdating = false;
      }
    }
  }

  Future<void> _determinePosition() async {
    try {
      Position pos = await LocationService.getCurrentLocation();
      if (_isDisposed || !mounted) return;
      
      _cachedPosition = pos;
      
      setState(() {
        _currentPosition = pos;
        _initialPosition = CameraPosition(target: LatLng(pos.latitude, pos.longitude), zoom: 18.0, tilt: 75.0);
        _isLocating = false;
      });
      final GoogleMapController controller = await _controller.future;
      controller.animateCamera(CameraUpdate.newCameraPosition(_initialPosition));
    } catch (e) {
      debugPrint("Error getting location: $e");
      if (mounted) setState(() => _isLocating = false);
    }
  }

  static const String _cleanMapStyle = '''[
    {"featureType": "poi","stylers": [{"visibility": "off"}]},
    {"featureType": "transit","stylers": [{"visibility": "off"}]},
    {"featureType": "road","elementType": "labels.icon","stylers": [{"visibility": "off"}]}
  ]''';

  void _onMapCreated(GoogleMapController controller) {
    if (_isDisposed) return;
    _controller.complete(controller);
    controller.setMapStyle(_cleanMapStyle);
  }

  void _buildMarkers() async {
    if (_isDisposed || !mounted) return;
    
    // Zoom Visibility: Hide markers if fully zoomed out
    if (_currentZoom < 10.0) {
      if (mounted && !_isDisposed) {
        setState(() {
          _markers = <Marker>{};
          _currentClusters = [];
          _renderPoints = [];
        });
      }
      return;
    }

    Set<Marker> newMarkers = <Marker>{};
    List<Issue> openIssues = _rawIssues.where((i) => i.status != 'resolved').toList();

    List<Issue> unclustered = List.from(openIssues);
    List<IssueClusterData> clusters = [];

    // Dynamic distance threshold: Closer zoom = smaller cluster radius
    // Base 150m at zoom 18. Doubles every zoom level out.
    double clusterRadiusMeters = 150.0 * math.pow(2, math.max(0.0, 18.0 - _currentZoom));

    // Emoji-based Clustering!
    while (unclustered.isNotEmpty) {
      Issue current = unclustered.removeAt(0);
      List<Issue> group = [current];
      List<Issue> toRemove = [];
      for (var other in unclustered) {
        if (current.emoji == other.emoji && Geolocator.distanceBetween(current.latitude, current.longitude, other.latitude, other.longitude) <= clusterRadiusMeters) {
          group.add(other);
          toRemove.add(other);
        }
      }
      unclustered.removeWhere((i) => toRemove.contains(i));
      
      double avgLat = group.map((i) => i.latitude).reduce((a, b) => a + b) / group.length;
      double avgLng = group.map((i) => i.longitude).reduce((a, b) => a + b) / group.length;
      
      clusters.add(IssueClusterData(
        latLng: LatLng(avgLat, avgLng),
        emoji: current.emoji,
        count: group.length,
        issue: current,
      ));
    }

    // Creating Invisible Markers for Tap Handling
    for (var c in clusters) {
      if (_isDisposed || !mounted) return;
      newMarkers.add(Marker(
        markerId: MarkerId(c.issue.id.toString()),
        position: c.latLng,
        alpha: 0.0, // Totally invisible, MapOverlayPainter handles visual
        onTap: () => _showIssueDetailsBottomSheet(c.issue),
      ));
    }

    if (mounted && !_isDisposed) {
      setState(() {
        _markers = newMarkers;
        _currentClusters = clusters;
      });
      _updateParticlePositions(forced: true);
    }
  }

  void _showIssueDetailsBottomSheet(Issue issue) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          boxShadow: AppTheme.softShadow,
        ),
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(issue.emoji, style: const TextStyle(fontSize: 40)),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(issue.title, style: Theme.of(context).textTheme.titleLarge),
                      Text(issue.department, style: TextStyle(color: AppTheme.primaryBlue, fontWeight: FontWeight.bold, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Description', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textDark.withOpacity(0.5), fontSize: 12)),
            const SizedBox(height: 4),
            Text(issue.description, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 32),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(60)),
              onPressed: () => Navigator.pop(context), 
              child: const Text('DISMISS')
            )
          ],
        ),
      ).animate().slideY(begin: 1, end: 0, duration: 400.ms, curve: Curves.easeOutCubic),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          GoogleMap(
            key: _mapKey, 
            initialCameraPosition: _initialPosition,
            onMapCreated: _onMapCreated,
            markers: _markers, // These are invisible tap zones
            // Removed redundant geofencing circles
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            buildingsEnabled: true,
            tiltGesturesEnabled: false,
            onCameraMove: (pos) => _updateParticlePositions(),
            onCameraIdle: () async {
              if (_isDisposed) return;
              final controller = await _controller.future;
              final zoom = await controller.getZoomLevel();
              
              if ((_currentZoom - zoom).abs() > 0.5) {
                _currentZoom = zoom;
                _buildMarkers(); 
              } else {
                _updateParticlePositions(forced: true);
              }
            },
          ),
          
          if (_isLoading && !_isLocating)
            const Center(child: CircularProgressIndicator(color: AppTheme.primaryBlue)),

          if (_isLocating)
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white, AppTheme.primaryBlue.withOpacity(0.1)],
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset('assets/images/logo.jpeg', height: 180)
                        .animate().scale(duration: 800.ms, curve: Curves.easeOutBack).fadeIn(),
                    const SizedBox(height: 32),
                    Text('AuraCity', 
                      style: GoogleFonts.outfit(fontSize: 32, fontWeight: FontWeight.w900, color: AppTheme.textDark)
                    ).animate(onPlay: (c) => c.repeat(reverse: true)).shimmer(duration: 1500.ms, color: AppTheme.accentCyan),
                    const SizedBox(height: 8),
                    const Text('Initializing Urban Intelligence...', style: TextStyle(color: AppTheme.textLight, fontWeight: FontWeight.bold, letterSpacing: 1.2))
                        .animate().fadeIn(delay: 400.ms),
                  ],
                ),
              ),
            ),

          // High-performance overlay drawing the raw emojis directly onto the screen without backgrounds
          IgnorePointer(
            child: CustomPaint(
              size: MediaQuery.of(context).size,
              painter: MapOverlayPainter(renderPoints: _renderPoints),
            ),
          ),

          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Container(
                margin: const EdgeInsets.only(top: 16),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: AppTheme.softShadow,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset('assets/images/logo.png', height: 28),
                    const SizedBox(width: 8),
                    Text('AuraCity', style: GoogleFonts.outfit(color: AppTheme.textDark, fontWeight: FontWeight.w900, fontSize: 18)),
                  ],
                ),
              ).animate().slideY(begin: -1, end: 0, duration: 600.ms, curve: Curves.easeOutCubic),
            ),
          ),
        ],
      ),
      floatingActionButton: (context.watch<AuthService>().isAdmin || context.watch<AuthService>().isResolver)
        ? null 
        : FloatingActionButton.extended(
            onPressed: () {
              if (_currentPosition != null) {
                context.push('/report', extra: {'lat': _currentPosition!.latitude, 'lng': _currentPosition!.longitude});
              }
            },
            backgroundColor: AppTheme.primaryBlue,
            label: const Text('REPORT ISSUE', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
            icon: const Icon(Icons.add_a_photo_outlined),
          ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(begin: const Offset(1,1), end: const Offset(1.05, 1.05), duration: 2000.ms, curve: Curves.easeInOut),
    );
  }
}

class MapOverlayPainter extends CustomPainter {
  final List<ClusterRenderData> renderPoints;
  MapOverlayPainter({required this.renderPoints});

  @override
  void paint(Canvas canvas, Size size) {
    final TextPainter tp = TextPainter(textDirection: TextDirection.ltr);

    final Paint badgeBgPaint = Paint()..color = AppTheme.priorityRed;
    final TextPainter badgeTp = TextPainter(textDirection: TextDirection.ltr);

    for (var p in renderPoints) {
      // Draw Urgency Heat Zones for high-density clusters
      if (p.count >= 3) {
        Color zoneColor = p.count >= 7 ? Colors.red.withOpacity(0.3) : Colors.amber.withOpacity(0.3);
        Color strokeColor = p.count >= 7 ? Colors.red : Colors.amber;
        
        double zoneRadius = 50.0 + (p.count * 3.0); // Radius grows with count
        
        final Paint zonePaint = Paint()
          ..color = zoneColor
          ..style = PaintingStyle.fill;
          
        final Paint zoneStroke = Paint()
          ..color = strokeColor.withOpacity(0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
          
        canvas.drawCircle(p.point, zoneRadius, zonePaint);
        canvas.drawCircle(p.point, zoneRadius, zoneStroke);
      }

      // Draw Emoji
      tp.text = TextSpan(text: p.emoji, style: const TextStyle(fontSize: 48, shadows: [
        Shadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 4))
      ]));
      tp.layout();
      tp.paint(canvas, p.point - Offset(tp.width / 2, tp.height / 2));

      // Draw Cluster Badge (if multiple identical issues in area)
      if (p.count > 1) {
        String badgeText = '${p.count}x';
        badgeTp.text = TextSpan(text: badgeText, style: const TextStyle(fontSize: 14, color: Colors.white, fontWeight: FontWeight.bold));
        badgeTp.layout();
        
        Offset badgeCenter = p.point + Offset(tp.width / 2 - 8, -tp.height / 2 + 8);
        double radius = badgeTp.width / 2 + 6;
        
        canvas.drawCircle(badgeCenter, radius, badgeBgPaint);
        badgeTp.paint(canvas, badgeCenter - Offset(badgeTp.width / 2, badgeTp.height / 2));
      }
    }
  }
  @override
  bool shouldRepaint(MapOverlayPainter oldDelegate) => true; 
}
