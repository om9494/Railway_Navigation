import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

class StationMapScreen extends StatefulWidget {
  final String selectedPlatform;
  final String destination;

  const StationMapScreen({
    Key? key,
    required this.selectedPlatform,
    required this.destination,
  }) : super(key: key);

  @override
  State<StationMapScreen> createState() => _StationMapScreenState();
}

class _StationMapScreenState extends State<StationMapScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;
  Position? _currentPosition;
  Timer? _locationTimer;
  bool _isNavigating = false;
  final List<Offset> _navigationPath = [];

  // Station map dimensions (in meters)
  final double stationWidth = 100.0;
  final double stationHeight = 80.0;

  // Platform positions
  final Map<String, Offset> _platformPositions = {
    'Platform 1': const Offset(10, 20),
    'Platform 2': const Offset(30, 20),
    'Platform 3': const Offset(50, 20),
    'Platform 4': const Offset(70, 20),
    'Platform 5': const Offset(90, 20),
    'Platform 6': const Offset(110, 20),
  };

  // Facility positions - reorganized to prevent overlapping
  final Map<String, Offset> _facilityPositions = {
    // Left section
    'Parking': const Offset(15, 45),
    'Auto Stand': const Offset(15, 60),
    'Taxi Stand': const Offset(15, 75),
    'Bus Stand': const Offset(15, 90),

    // Left-center section
    'Washroom': const Offset(35, 45),
    'Restroom': const Offset(35, 60),
    'Railway Office': const Offset(35, 75),
    'Tourist Information': const Offset(35, 90),

    // Center section
    'Food Court': const Offset(60, 45),
    'Shops': const Offset(60, 60),
    'ATM': const Offset(60, 75),
    'Metro Station': const Offset(60, 90),

    // Right-center section
    'Waiting Room': const Offset(85, 45),
    'Information Desk': const Offset(85, 60),
    'Lost & Found': const Offset(85, 75),
    'Left Luggage': const Offset(85, 90),

    // Right section
    'Ticket Counter': const Offset(110, 45),
    'Police Station': const Offset(110, 60),
    'Medical Room': const Offset(110, 75),
    'Registration Office': const Offset(110, 90),
  };

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(seconds: 30),
      vsync: this,
    );
    _animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.linear,
      ),
    )..addListener(() {
        setState(() {});
      });
    _setupLocationTracking();
    _generateNavigationPath();
  }

  Future<void> _setupLocationTracking() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return;
      }
    }

    _startLocationUpdates();
  }

  void _startLocationUpdates() {
    _locationTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      final position = await Geolocator.getCurrentPosition();
      setState(() {
        _currentPosition = position;
        _updateNavigationProgress();
      });
    });
  }

  void _generateNavigationPath() {
    final startPoint = _platformPositions[widget.selectedPlatform]!;
    final endPoint = _facilityPositions[widget.destination]!;

    // Generate path points
    _navigationPath.clear();
    _navigationPath.add(startPoint);

    // Calculate intermediate points for a smoother path
    final midY = (startPoint.dy + endPoint.dy) / 2;

    // Add intermediate points for a more realistic path
    if (startPoint.dx < endPoint.dx) {
      // Moving right
      _navigationPath.add(Offset(startPoint.dx, startPoint.dy + 15));
      _navigationPath.add(Offset(startPoint.dx, midY));

      // Add more intermediate points for smoother movement
      final distance = (endPoint.dx - startPoint.dx);
      final steps = (distance / 15).ceil(); // One point every 15 units
      for (var i = 1; i <= steps; i++) {
        final x = startPoint.dx + (distance * i / steps);
        _navigationPath.add(Offset(x, midY));
      }

      _navigationPath.add(Offset(endPoint.dx, midY));
      _navigationPath.add(Offset(endPoint.dx, endPoint.dy));
    } else {
      // Moving left
      _navigationPath.add(Offset(startPoint.dx, startPoint.dy + 15));
      _navigationPath.add(Offset(startPoint.dx, midY));

      // Add more intermediate points for smoother movement
      final distance = (startPoint.dx - endPoint.dx);
      final steps = (distance / 15).ceil(); // One point every 15 units
      for (var i = 1; i <= steps; i++) {
        final x = startPoint.dx - (distance * i / steps);
        _navigationPath.add(Offset(x, midY));
      }

      _navigationPath.add(Offset(endPoint.dx, midY));
      _navigationPath.add(Offset(endPoint.dx, endPoint.dy));
    }

    setState(() {
      _isNavigating = true;
    });

    // Start the animation but don't auto-complete
    _animationController.stop();
    _animationController.reset();
    _animationController.forward();
  }

  void _updateNavigationProgress() {
    if (!_isNavigating || _navigationPath.isEmpty) return;

    final progress = _animation.value;

    // Update the UI but don't auto-complete
    setState(() {});

    // Only show completion dialog if manually triggered
    if (progress >= 1.0) {
      _animationController.stop();
    }
  }

  // Add method to manually complete navigation
  void _completeNavigation() {
    setState(() {
      _isNavigating = false;
    });
    _animationController.stop();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Arrival'),
        content: Text('Have you reached ${widget.destination}?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('No, Continue Navigation'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Yes, End Navigation'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final mapHeight = screenSize.height * 0.75; // 75% of screen height

    return Scaffold(
      appBar: AppBar(
        title: const Text('Station Navigation'),
        backgroundColor: const Color(0xFF1A237E),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.2),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: InteractiveViewer(
                  boundaryMargin: const EdgeInsets.all(20),
                  minScale: 0.5,
                  maxScale: 4.0,
                  constrained: true,
                  child: SizedBox(
                    width: screenSize.width,
                    height: mapHeight,
                    child: CustomPaint(
                      painter: StationMapPainter(
                        platformPositions: _platformPositions,
                        facilityPositions: _facilityPositions,
                        selectedPlatform: widget.selectedPlatform,
                        destination: widget.destination,
                        navigationPath: _navigationPath,
                        navigationProgress: _animation.value,
                        isNavigating: _isNavigating,
                        screenSize: screenSize, // Pass screen size to painter
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_isNavigating)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.2),
                    blurRadius: 10,
                    spreadRadius: 2,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Navigating to ${widget.destination}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: _animation.value,
                    backgroundColor: Colors.grey[200],
                    valueColor:
                        AlwaysStoppedAnimation<Color>(Colors.blue[600]!),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _completeNavigation,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue[600],
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text('Complete Navigation'),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _getDirections() {
    final startPoint = _platformPositions[widget.selectedPlatform]!;
    final endPoint = _facilityPositions[widget.destination]!;

    String directions = 'Directions:\n';

    // Add step-by-step directions
    if (startPoint.dx < endPoint.dx) {
      directions += '1. Exit ${widget.selectedPlatform} and turn right\n';
    } else {
      directions += '1. Exit ${widget.selectedPlatform} and turn left\n';
    }

    if (startPoint.dy < endPoint.dy) {
      directions += '2. Walk straight ahead towards the main concourse\n';
    } else {
      directions += '2. Walk towards the station entrance\n';
    }

    // Add specific facility-based directions
    switch (widget.destination) {
      case 'Ticket Counter':
        directions += '3. Look for the ticket counter signs\n';
        break;
      case 'Washroom':
        directions += '3. Follow the washroom signs\n';
        break;
      case 'Food Court':
        directions += '3. Head towards the food court area\n';
        break;
      default:
        directions += '3. Follow the signs for ${widget.destination}\n';
    }

    directions +=
        '4. Your destination will be on your ${endPoint.dx > startPoint.dx ? 'right' : 'left'} side';

    return directions;
  }

  @override
  void dispose() {
    _animationController.dispose();
    _locationTimer?.cancel();
    super.dispose();
  }
}

class StationMapPainter extends CustomPainter {
  final Map<String, Offset> platformPositions;
  final Map<String, Offset> facilityPositions;
  final String selectedPlatform;
  final String destination;
  final List<Offset> navigationPath;
  final double navigationProgress;
  final bool isNavigating;
  final Size screenSize;

  StationMapPainter({
    required this.platformPositions,
    required this.facilityPositions,
    required this.selectedPlatform,
    required this.destination,
    required this.navigationPath,
    required this.navigationProgress,
    required this.isNavigating,
    required this.screenSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 120;
    final iconScale = (screenSize.width < 600)
        ? 0.7
        : 1.0; // Smaller icons on smaller screens

    // Draw background
    final backgroundPaint = Paint()..color = Colors.grey[50]!;
    canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height), backgroundPaint);

    // Draw grid
    final gridPaint = Paint()
      ..color = Colors.grey[300]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;

    for (var i = 0; i <= 120; i += 10) {
      canvas.drawLine(
        Offset(i * scale, 0),
        Offset(i * scale, size.height),
        gridPaint,
      );
      canvas.drawLine(
        Offset(0, i * scale),
        Offset(size.width, i * scale),
        gridPaint,
      );
    }

    // Draw walkways
    final walkwayPaint = Paint()
      ..color = Colors.blue[100]!
      ..style = PaintingStyle.fill;

    final walkwayBorderPaint = Paint()
      ..color = Colors.blue[300]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    // Draw platforms with smaller size
    platformPositions.forEach((platform, position) {
      final isSelected = platform == selectedPlatform;
      final platformSize = 10 * scale * iconScale;

      final rect = RRect.fromLTRBR(
        position.dx * scale,
        position.dy * scale,
        (position.dx + platformSize) * scale,
        (position.dy + platformSize * 2) * scale,
        Radius.circular(4 * scale),
      );

      // Draw platform
      canvas.drawRRect(
        rect.shift(const Offset(2, 2)),
        Paint()
          ..color = Colors.black.withOpacity(0.2)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..style = PaintingStyle.fill
          ..color = isSelected ? Colors.blue[600]! : Colors.grey[300]!,
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = isSelected ? Colors.blue[800]! : Colors.grey[500]!
          ..strokeWidth = 2,
      );

      // Draw platform label
      final textPainter = TextPainter(
        text: TextSpan(
          text: platform,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black87,
            fontSize: 10 * scale * iconScale,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(
          (position.dx + platformSize / 2 - textPainter.width / (2 * scale)) *
              scale,
          (position.dy + platformSize / 2) * scale,
        ),
      );
    });

    // Draw facilities with smaller icons
    facilityPositions.forEach((facility, position) {
      final isDestination = facility == destination;
      final center = Offset(position.dx * scale, position.dy * scale);
      final radius = 8 * scale * iconScale;

      // Draw facility icon
      if (isDestination) {
        canvas.drawCircle(
          center,
          radius * 1.3,
          Paint()
            ..color = Colors.red.withOpacity(0.3)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
      }

      canvas.drawCircle(
        center.translate(1, 1),
        radius,
        Paint()
          ..color = Colors.black.withOpacity(0.2)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );

      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.fill
          ..color = isDestination ? Colors.red : Colors.green[600]!,
      );

      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = Colors.white
          ..strokeWidth = 1.5,
      );

      // Draw facility icon
      final icon = isDestination ? Icons.place : Icons.local_activity;
      final iconPainter = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(icon.codePoint),
          style: TextStyle(
            fontSize: 12 * scale * iconScale,
            fontFamily: icon.fontFamily,
            color: Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      iconPainter.layout();
      iconPainter.paint(
        canvas,
        Offset(
          center.dx - iconPainter.width / 2,
          center.dy - iconPainter.height / 2,
        ),
      );

      // Draw facility label with word wrapping
      final words = facility.split(' ');
      var yOffset = center.dy + radius + 4;

      for (var word in words) {
        final labelPainter = TextPainter(
          text: TextSpan(
            text: word,
            style: TextStyle(
              color: Colors.black87,
              fontSize: 8 * scale * iconScale,
              fontWeight: FontWeight.w600,
            ),
          ),
          textDirection: TextDirection.ltr,
        );
        labelPainter.layout();

        final labelBackground = RRect.fromLTRBR(
          center.dx - labelPainter.width / 2 - 2,
          yOffset,
          center.dx + labelPainter.width / 2 + 2,
          yOffset + labelPainter.height + 2,
          const Radius.circular(2),
        );

        canvas.drawRRect(
          labelBackground.shift(const Offset(1, 1)),
          Paint()..color = Colors.black.withOpacity(0.1),
        );
        canvas.drawRRect(
          labelBackground,
          Paint()..color = Colors.white,
        );

        labelPainter.paint(
          canvas,
          Offset(
            center.dx - labelPainter.width / 2,
            yOffset + 1,
          ),
        );

        yOffset += labelPainter.height + 1;
      }
    });

    // Draw navigation path
    if (isNavigating && navigationPath.isNotEmpty) {
      final pathPaint = Paint()
        ..color = Colors.blue[300]!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * iconScale;

      final activePaint = Paint()
        ..color = Colors.blue[600]!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * iconScale;

      final path = Path();
      path.moveTo(
        navigationPath[0].dx * scale,
        navigationPath[0].dy * scale,
      );

      for (var point in navigationPath.skip(1)) {
        path.lineTo(point.dx * scale, point.dy * scale);
      }

      canvas.drawPath(path, pathPaint);

      if (navigationProgress > 0) {
        final activePath = Path();
        final pathLength = navigationPath.length;
        final currentIndex = (navigationProgress * (pathLength - 1)).floor();
        final progress = (navigationProgress * (pathLength - 1)) % 1;

        activePath.moveTo(
          navigationPath[0].dx * scale,
          navigationPath[0].dy * scale,
        );

        for (var i = 1; i <= currentIndex; i++) {
          activePath.lineTo(
            navigationPath[i].dx * scale,
            navigationPath[i].dy * scale,
          );
        }

        if (currentIndex < pathLength - 1) {
          final currentPoint = Offset.lerp(
            Offset(
              navigationPath[currentIndex].dx * scale,
              navigationPath[currentIndex].dy * scale,
            ),
            Offset(
              navigationPath[currentIndex + 1].dx * scale,
              navigationPath[currentIndex + 1].dy * scale,
            ),
            progress,
          )!;

          activePath.lineTo(currentPoint.dx, currentPoint.dy);

          // Draw user location
          final pulseRadius =
              (1 + (DateTime.now().millisecondsSinceEpoch % 1000) / 1000) *
                  6 *
                  scale *
                  iconScale;

          canvas.drawCircle(
            currentPoint,
            pulseRadius,
            Paint()
              ..color = Colors.blue[400]!.withOpacity(0.3)
              ..style = PaintingStyle.fill,
          );

          canvas.drawCircle(
            currentPoint,
            4 * scale * iconScale,
            Paint()
              ..color = Colors.blue[600]!
              ..style = PaintingStyle.fill,
          );
          canvas.drawCircle(
            currentPoint,
            4 * scale * iconScale,
            Paint()
              ..color = Colors.white
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );
        }

        canvas.drawPath(activePath, activePaint);
      }
    }
  }

  @override
  bool shouldRepaint(StationMapPainter oldDelegate) {
    return oldDelegate.selectedPlatform != selectedPlatform ||
        oldDelegate.destination != destination ||
        oldDelegate.navigationProgress != navigationProgress ||
        oldDelegate.isNavigating != isNavigating;
  }
}
