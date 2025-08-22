import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'station_map_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  final _searchController = TextEditingController();
  final _pnrController = TextEditingController();
  String? _selectedPlatform;
  final Set<String> _selectedFacilities = {};
  String? _selectedLocation;
  late AnimationController _navigationController;
  late Animation<double> _navigationAnimation;
  Offset? _startPosition;
  Offset? _endPosition;

  // Add new properties for navigation
  List<Offset> _navigationPoints = [];
  bool _isNavigating = false;
  int _currentNavigationIndex = 0;

  // Add new properties for chatbot
  final TextEditingController _chatController = TextEditingController();
  final ScrollController _chatScrollController = ScrollController();
  final List<Map<String, String>> _chatMessages = [];
  final bool _isChatOpen = false;
  late GenerativeModel _model;
  bool _isLoading = false;

  final List<String> _platforms = [
    'Platform 1',
    'Platform 2',
    'Platform 3',
    'Platform 4',
    'Platform 5',
    'Platform 6',
  ];

  final List<String> _facilities = [
    'Washroom',
    'Restroom',
    'Food Court',
    'Shops',
    'Waiting Room',
    'Ticket Counter',
    'Information Desk',
    'Police Station',
    'Medical Room',
    'Lost & Found',
    'Parking',
    'Auto Stand',
    'Taxi Stand',
    'Bus Stand',
    'Metro Station',
    'Railway Office',
    'Registration Office',
    'Tourist Information',
    'Left Luggage',
    'ATM',
  ];

  // Update facility positions to be more realistic
  final Map<String, Offset> _facilityPositions = {
    'Washroom': const Offset(0.2, 0.3),
    'Restroom': const Offset(0.8, 0.3),
    'Food Court': const Offset(0.5, 0.2),
    'Shops': const Offset(0.3, 0.5),
    'Waiting Room': const Offset(0.7, 0.5),
    'Ticket Counter': const Offset(0.5, 0.7),
    'Information Desk': const Offset(0.2, 0.7),
    'Police Station': const Offset(0.8, 0.7),
    'Medical Room': const Offset(0.4, 0.4),
    'Lost & Found': const Offset(0.6, 0.4),
    'Parking': const Offset(0.1, 0.5),
    'Auto Stand': const Offset(0.9, 0.5),
    'Taxi Stand': const Offset(0.1, 0.7),
    'Bus Stand': const Offset(0.9, 0.7),
    'Metro Station': const Offset(0.5, 0.9),
    'Railway Office': const Offset(0.3, 0.3),
    'Registration Office': const Offset(0.7, 0.3),
    'Tourist Information': const Offset(0.4, 0.6),
    'Left Luggage': const Offset(0.6, 0.6),
    'ATM': const Offset(0.5, 0.5),
  };

  @override
  void initState() {
    super.initState();
    _navigationController = AnimationController(
      duration: const Duration(seconds: 8),
      vsync: this,
    );
    _navigationAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _navigationController,
        curve: Curves.easeInOut,
      ),
    );

    // Initialize Gemini model with safety settings
    _model = GenerativeModel(
      model: 'gemini-1.5-flash',
      apiKey: 'AIzaSyBGHhSshEWG8xXYFaohSr98O3-cUdCh0EE',
      generationConfig: GenerationConfig(
        temperature: 1,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 8192,
      ),
    );

    // Add initial greeting message
    _chatMessages.add({
      'role': 'assistant',
      'content':
          'Hello! I\'m your railway complaint assistant. How can I help you today?'
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _pnrController.dispose();
    _navigationController.dispose();
    _chatController.dispose();
    _chatScrollController.dispose();
    super.dispose();
  }

  void _startNavigation(String facility) {
    if (_selectedPlatform == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a platform first'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StationMapScreen(
          selectedPlatform: _selectedPlatform!,
          destination: facility,
        ),
      ),
    );
  }

  void _generateNavigationPath() {
    final platformNumber = int.parse(_selectedPlatform!.split(' ')[1]);
    final startX = 20.0 + (platformNumber - 1) * 60.0 + 20.0;
    const startY = 20.0 + 100.0; // Middle of the platform

    final endPos = _facilityPositions[_selectedLocation!]! * 300;

    // Generate intermediate points for a more realistic path
    _navigationPoints = [
      Offset(startX, startY),
      Offset(startX, startY + 50), // Down from platform
      Offset(endPos.dx, startY + 50), // Across the station
      Offset(endPos.dx, endPos.dy), // Up to destination
    ];
  }

  void _showStationMap(String facility) {
    setState(() {
      _selectedLocation = facility;
      _isNavigating = false;
      _navigationPoints = [];
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Station Map - $facility',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2196F3),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      setState(() {
                        _selectedLocation = null;
                        _navigationController.stop();
                      });
                      Navigator.pop(context);
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: InteractiveViewer(
                boundaryMargin: const EdgeInsets.all(20),
                minScale: 0.5,
                maxScale: 2.0,
                child: Stack(
                  children: [
                    // Station Map Background
                    Container(
                      margin: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey[400]!),
                      ),
                      child: Stack(
                        children: [
                          // Draw roads and flyovers
                          CustomPaint(
                            size: const Size(300, 300),
                            painter: StationMapPainter(
                              platforms: _platforms,
                              selectedPlatform: _selectedPlatform,
                              navigationPoints: _navigationPoints,
                              isNavigating: _isNavigating,
                            ),
                          ),
                          // Platforms
                          ...List.generate(
                              6,
                              (index) => Positioned(
                                    left: 20 + (index * 60.0),
                                    top: 20,
                                    child: Container(
                                      width: 40,
                                      height: 200,
                                      decoration: BoxDecoration(
                                        color: _selectedPlatform ==
                                                'Platform ${index + 1}'
                                            ? const Color(0xFF4CAF50)
                                            : Colors.grey[400],
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      child: Center(
                                        child: Text(
                                          '${index + 1}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  )),
                          // Facility Markers
                          ..._facilityPositions.entries
                              .map((entry) => Positioned(
                                    left: entry.value.dx * 300,
                                    top: entry.value.dy * 300,
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _selectedLocation = entry.key;
                                        });
                                      },
                                      child: Container(
                                        width: 20,
                                        height: 20,
                                        decoration: BoxDecoration(
                                          color: _selectedLocation == entry.key
                                              ? Colors.red
                                              : Colors.blue,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Center(
                                          child: Text(
                                            entry.key[0],
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  )),
                          // Navigation Path and User Pointer
                          if (_isNavigating && _navigationPoints.isNotEmpty)
                            AnimatedBuilder(
                              animation: _navigationAnimation,
                              builder: (context, child) {
                                final progress = _navigationAnimation.value;
                                final segment =
                                    (progress * (_navigationPoints.length - 1))
                                        .floor();
                                final segmentProgress = (progress *
                                        (_navigationPoints.length - 1)) -
                                    segment;

                                // Ensure we don't access an index beyond the array bounds
                                final currentPoint =
                                    segment < _navigationPoints.length - 1
                                        ? Offset.lerp(
                                            _navigationPoints[segment],
                                            _navigationPoints[segment + 1],
                                            segmentProgress,
                                          )!
                                        : _navigationPoints[
                                            _navigationPoints.length - 1];

                                return Stack(
                                  children: [
                                    CustomPaint(
                                      size: const Size(300, 300),
                                      painter: NavigationPathPainter(
                                        points: _navigationPoints,
                                        progress: progress,
                                      ),
                                    ),
                                    Positioned(
                                      left: currentPoint.dx - 10,
                                      top: currentPoint.dy - 10,
                                      child: Container(
                                        width: 20,
                                        height: 20,
                                        decoration: const BoxDecoration(
                                          color: Colors.green,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.person,
                                          color: Colors.white,
                                          size: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_selectedLocation != null) ...[
                    Text(
                      'Directions to $_selectedLocation:',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2196F3),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _getDirections(_selectedLocation!),
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => _startNavigation(_selectedLocation!),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4CAF50),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text(
                          'Start Navigation',
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getDirections(String facility) {
    // Example directions based on facility position
    final position = _facilityPositions[facility]!;
    if (position.dx < 0.5) {
      return 'Head towards the left side of the station. $facility is located on the left wing.';
    } else if (position.dx > 0.5) {
      return 'Head towards the right side of the station. $facility is located on the right wing.';
    } else {
      return 'Head towards the center of the station. $facility is located in the main area.';
    }
  }

  void _showChatBot() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Container(
          height: MediaQuery.of(context).size.height * 0.8,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(20)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Railway Complaint Assistant',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2196F3),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification is ScrollEndNotification) {
                      setState(() {}); // Trigger rebuild after scroll
                    }
                    return true;
                  },
                  child: ListView.builder(
                    controller: _chatScrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _chatMessages.length,
                    itemBuilder: (context, index) {
                      final message = _chatMessages[index];
                      final isUser = message['role'] == 'user';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Align(
                          alignment: isUser
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.75,
                            ),
                            margin: const EdgeInsets.only(bottom: 4),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: isUser
                                  ? const Color(0xFF2196F3)
                                  : const Color(0xFFE3F2FD),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              message['content']!,
                              style: TextStyle(
                                color: isUser
                                    ? Colors.white
                                    : const Color(0xFF2196F3),
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              if (_isLoading)
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.blue[600]!),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Assistant is typing...',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              Container(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 16,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _chatController,
                        onSubmitted: (value) {
                          if (!_isLoading) {
                            _sendMessage(value);
                            _chatController.clear();
                          }
                        },
                        decoration: InputDecoration(
                          hintText: 'Type your complaint...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF5F5F5),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: _isLoading
                          ? null
                          : () {
                              _sendMessage(_chatController.text);
                              _chatController.clear();
                            },
                      icon: _isLoading
                          ? SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.blue[600]!),
                              ),
                            )
                          : const Icon(Icons.send, color: Color(0xFF2196F3)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _sendMessage(String message) async {
    if (message.trim().isEmpty) return;

    setState(() {
      _chatMessages.add({'role': 'user', 'content': message});
      _isLoading = true;
    });

    // Force rebuild to show new message immediately
    if (mounted) setState(() {});

    // Scroll after user message
    await _scrollToBottom();

    try {
      final prompt =
          '''You are a helpful railway complaint registration assistant. 
Only handle railway-related complaints and queries. 
If the user asks about anything else, politely redirect them to focus on railway-related issues.

Current conversation:
${_chatMessages.map((msg) => "${msg['role']}: ${msg['content']}").join('\n')}

User: $message''';

      final response = await _model.generateContent([
        Content.text(prompt),
      ]);

      final responseText = response.text ??
          'I apologize, but I could not process your request at the moment. Please try rephrasing your question.';

      if (mounted) {
        setState(() {
          _chatMessages.add({
            'role': 'assistant',
            'content': responseText,
          });
          _isLoading = false;
        });

        // Force rebuild to show assistant response immediately
        setState(() {});

        // Scroll after assistant response
        await _scrollToBottom();
      }
    } catch (e) {
      print('Error in chat: $e');
      if (mounted) {
        setState(() {
          _chatMessages.add({
            'role': 'assistant',
            'content':
                'I apologize, but I encountered an error while processing your request. Please try again in a moment.',
          });
          _isLoading = false;
        });

        // Force rebuild and scroll after error message
        setState(() {});
        await _scrollToBottom();
      }
    }
  }

  Future<void> _scrollToBottom() async {
    // Wait for the frame to be built
    await Future.delayed(const Duration(milliseconds: 100));
    if (_chatScrollController.hasClients) {
      await _chatScrollController.animateTo(
        _chatScrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue[100],
      appBar: AppBar(
        backgroundColor: Colors.blue[100],
        elevation: 0,
        title: Text(
          'Railway Navigation',
          style: TextStyle(
            color: Colors.blue[900],
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            color: Colors.blue[700],
            onPressed: () {
              Navigator.pushReplacementNamed(context, '/login');
            },
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.blue[100]!,
              Colors.blue[50]!,
            ],
          ),
        ),
        child: _buildBody(),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.blue[700],
        unselectedItemColor: Colors.blue[300],
        backgroundColor: Colors.white,
        elevation: 8,
        onTap: _onItemTapped,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.search),
            label: 'Search',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 60.0),
        child: FloatingActionButton(
          onPressed: _showChatBot,
          backgroundColor: Colors.blue[600],
          child: const Icon(Icons.chat),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildBody() {
    return IndexedStack(
      index: _selectedIndex,
      children: [
        _buildHomeTab(),
        _buildSearchTab(),
        _buildProfileTab(),
      ],
    );
  }

  Widget _buildHomeTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quick Actions',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue[700],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildQuickActionButton(
                      icon: Icons.train,
                      label: 'Find Train',
                      onTap: () {
                        setState(() {
                          _selectedIndex = 1;
                        });
                      },
                    ),
                    _buildQuickActionButton(
                      icon: Icons.info_outline,
                      label: 'Check Status',
                      onTap: () {
                        Navigator.pushNamed(context, '/pnr');
                      },
                    ),
                    _buildQuickActionButton(
                      icon: Icons.place,
                      label: 'Platform',
                      onTap: () {
                        setState(() {
                          _selectedIndex = 1;
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Platform & Facilities',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue[700],
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Search Train Number or Name',
                    prefixIcon: Icon(Icons.search, color: Colors.blue[600]),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.blue[200]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.blue[200]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.blue[600]!),
                    ),
                    filled: true,
                    fillColor: Colors.blue[50],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Facilities',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue[700],
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _buildFacilityChip('Washroom'),
                    _buildFacilityChip('Restroom'),
                    _buildFacilityChip('Food Court'),
                    _buildFacilityChip('Shops'),
                    _buildFacilityChip('Waiting Room'),
                    _buildFacilityChip('Ticket Counter'),
                    _buildFacilityChip('Information Desk'),
                    _buildFacilityChip('Police Station'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search Train Number or Name',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: const Icon(Icons.search, color: Color(0xFF2196F3)),
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Platform & Facilities',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2196F3),
                  ),
                ),
                const SizedBox(height: 15),
                DropdownButtonFormField<String>(
                  value: _selectedPlatform,
                  decoration: InputDecoration(
                    labelText: 'Select Platform',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon:
                        const Icon(Icons.location_on, color: Color(0xFF2196F3)),
                    filled: true,
                    fillColor: const Color(0xFFF5F5F5),
                  ),
                  items: _platforms.map((String platform) {
                    return DropdownMenuItem<String>(
                      value: platform,
                      child: Text(platform),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedPlatform = newValue;
                    });
                  },
                ),
                const SizedBox(height: 20),
                const Text(
                  'Facilities',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2196F3),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _facilities.map((String facility) {
                    return FilterChip(
                      label: Text(facility),
                      selected: _selectedFacilities.contains(facility),
                      onSelected: (bool selected) {
                        setState(() {
                          if (selected) {
                            _selectedFacilities.add(facility);
                            _showStationMap(facility);
                          } else {
                            _selectedFacilities.remove(facility);
                          }
                        });
                      },
                      backgroundColor: const Color(0xFFE3F2FD),
                      selectedColor: const Color(0xFF2196F3),
                      labelStyle: const TextStyle(color: Color(0xFF2196F3)),
                      checkmarkColor: Colors.white,
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          const Text(
            'Available Trains',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 20),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 10,
            itemBuilder: (context, index) {
              return Container(
                margin: const EdgeInsets.only(bottom: 15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(
                      color: Color(0xFFE3F2FD),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.train, color: Color(0xFF2196F3)),
                  ),
                  title: Text(
                    'Train ${1000 + index}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2196F3),
                    ),
                  ),
                  subtitle: Text(
                    'Platform ${index + 1}',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios,
                      color: Color(0xFF2196F3)),
                  onTap: () {
                    // Handle train selection
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatusTab() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: TextField(
              controller: _pnrController,
              decoration: InputDecoration(
                hintText: 'Enter PNR Number',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: const Icon(Icons.confirmation_number,
                    color: Color(0xFF2196F3)), // Blue
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                // Handle PNR status check
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CAF50), // Green
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Check Status',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 30),
          const Text(
            'Recent Status Checks',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: ListView.builder(
              itemCount: 5,
              itemBuilder: (context, index) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 15),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: Color(0xFFE8F5E9),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check_circle,
                          color: Color(0xFF4CAF50)), // Green
                    ),
                    title: Text(
                      'PNR: ${1000000000 + index}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2196F3), // Blue
                      ),
                    ),
                    subtitle: Text(
                      'Status: On Time',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios,
                        color: Color(0xFF2196F3)), // Blue
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Color(0xFFE53935),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person,
              size: 100,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'John Doe',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            'john.doe@example.com',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
          const SizedBox(height: 30),
          // Profile Menu Container
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Account Settings',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2196F3),
                  ),
                ),
                const SizedBox(height: 10),
                _buildProfileMenuItem(
                  icon: Icons.person_outline,
                  title: 'Edit Profile',
                  onTap: () {
                    // Handle edit profile
                  },
                ),
                const Divider(),
                _buildProfileMenuItem(
                  icon: Icons.notifications_outlined,
                  title: 'Notifications',
                  onTap: () {
                    // Handle notifications
                  },
                ),
                const Divider(),
                _buildProfileMenuItem(
                  icon: Icons.security_outlined,
                  title: 'Security',
                  onTap: () {
                    // Handle security
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Recent PNR History Container
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Recent PNR History',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2196F3),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pushNamed(context, '/pnr');
                      },
                      child: const Text(
                        'Check New PNR',
                        style: TextStyle(
                          color: Color(0xFF4CAF50),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: 5,
                  itemBuilder: (context, index) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F5),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: Color(0xFFE8F5E9),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_circle,
                            color: Color(0xFF4CAF50),
                            size: 20,
                          ),
                        ),
                        title: Text(
                          'PNR: ${1000000000 + index}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2196F3),
                          ),
                        ),
                        subtitle: const Text(
                          'Status: On Time',
                          style: TextStyle(
                            color: Color(0xFF4CAF50),
                          ),
                        ),
                        trailing: const Icon(
                          Icons.arrow_forward_ios,
                          color: Color(0xFF2196F3),
                          size: 16,
                        ),
                        onTap: () {
                          // Handle PNR details view
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Support and Logout Container
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                _buildProfileMenuItem(
                  icon: Icons.help_outline,
                  title: 'Help & Support',
                  onTap: () {
                    // Handle help & support
                  },
                ),
                const Divider(),
                _buildProfileMenuItem(
                  icon: Icons.logout,
                  title: 'Logout',
                  onTap: () {
                    Navigator.pushReplacementNamed(context, '/login');
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.blue[50],
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.blue[200]!),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 30,
              color: Colors.blue[600],
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: Colors.blue[700],
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFacilityChip(String label) {
    return Chip(
      label: Text(
        label,
        style: TextStyle(
          color: Colors.blue[700],
          fontSize: 12,
        ),
      ),
      backgroundColor: Colors.blue[50],
      side: BorderSide(color: Colors.blue[200]!),
    );
  }

  Widget _buildProfileMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF2196F3)),
      title: Text(
        title,
        style: const TextStyle(
          color: Color(0xFF2196F3),
          fontSize: 16,
        ),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, color: Color(0xFF2196F3)),
      onTap: onTap,
    );
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }
}

class StationMapPainter extends CustomPainter {
  final List<String> platforms;
  final String? selectedPlatform;
  final List<Offset> navigationPoints;
  final bool isNavigating;

  StationMapPainter({
    required this.platforms,
    required this.selectedPlatform,
    required this.navigationPoints,
    required this.isNavigating,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw main roads
    final roadPaint = Paint()
      ..color = Colors.grey[400]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20;

    // Horizontal road
    canvas.drawLine(
      Offset(0, size.height * 0.5),
      Offset(size.width, size.height * 0.5),
      roadPaint,
    );

    // Vertical road
    canvas.drawLine(
      Offset(size.width * 0.5, 0),
      Offset(size.width * 0.5, size.height),
      roadPaint,
    );

    // Draw flyovers
    final flyoverPaint = Paint()
      ..color = Colors.grey[600]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 15;

    // Horizontal flyover
    canvas.drawLine(
      Offset(0, size.height * 0.3),
      Offset(size.width, size.height * 0.3),
      flyoverPaint,
    );

    // Vertical flyover
    canvas.drawLine(
      Offset(size.width * 0.3, 0),
      Offset(size.width * 0.3, size.height),
      flyoverPaint,
    );

    // Draw platform connections
    final platformPaint = Paint()
      ..color = Colors.grey[300]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10;

    for (int i = 0; i < platforms.length - 1; i++) {
      final startX = 20 + (i * 60.0) + 20;
      final endX = 20 + ((i + 1) * 60.0) + 20;
      canvas.drawLine(
        Offset(startX, 20 + 100),
        Offset(endX, 20 + 100),
        platformPaint,
      );
    }
  }

  @override
  bool shouldRepaint(StationMapPainter oldDelegate) {
    return oldDelegate.selectedPlatform != selectedPlatform ||
        oldDelegate.isNavigating != isNavigating ||
        oldDelegate.navigationPoints != navigationPoints;
  }
}

class NavigationPathPainter extends CustomPainter {
  final List<Offset> points;
  final double progress;

  NavigationPathPainter({
    required this.points,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw the complete path in light blue
    final lightPaint = Paint()
      ..color = Colors.blue.withOpacity(0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    final path = Path();
    if (points.isNotEmpty) {
      path.moveTo(points[0].dx, points[0].dy);
      for (int i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
    }
    canvas.drawPath(path, lightPaint);

    // Draw the animated tracer in bright blue
    final tracerPaint = Paint()
      ..color = Colors.blue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    final tracerPath = Path();
    if (points.isNotEmpty) {
      tracerPath.moveTo(points[0].dx, points[0].dy);
      final currentSegment = (progress * (points.length - 1)).floor();

      for (int i = 1; i <= currentSegment; i++) {
        tracerPath.lineTo(points[i].dx, points[i].dy);
      }

      if (currentSegment < points.length - 1) {
        final segmentProgress =
            (progress * (points.length - 1)) - currentSegment;
        final currentPoint = Offset.lerp(
          points[currentSegment],
          points[currentSegment + 1],
          segmentProgress,
        )!;
        tracerPath.lineTo(currentPoint.dx, currentPoint.dy);
      }
    }
    canvas.drawPath(tracerPath, tracerPaint);
  }

  @override
  bool shouldRepaint(NavigationPathPainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.progress != progress;
  }
}
