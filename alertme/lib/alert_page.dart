import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'services/background_task_service.dart';
import 'services/notification_service.dart';
import 'services/alert_api_service.dart';

class AlertPage extends StatefulWidget {
  const AlertPage({super.key});

  @override
  State<AlertPage> createState() => _AlertPageState();
}

class _AlertPageState extends State<AlertPage> {
  final Map<String, Duration> _intervalOptions = {
    '15 seconds': const Duration(seconds: 15),
    '30 seconds': const Duration(seconds: 30),
    '1 minute': const Duration(minutes: 1),
    '5 minutes': const Duration(minutes: 5),
  };
  String _selectedIntervalLabel = '15 seconds';
  Duration _selectedInterval = const Duration(seconds: 15);
  final List<int> _beepCountOptions = [1, 2, 3, 4, 5];
  int _selectedBeepCount = 3;
  Timer? _alertTimer;
  DateTime? _nextAlertAt;
  String _statusText = 'No active alert';
  bool _isRunning = false;
  final TextEditingController _customSecondsController = TextEditingController();
  List<Alert> _serverAlerts = [];

  @override
  void initState() {
    super.initState();
    _loadAlertsFromServer();
  }

  @override
  void dispose() {
    _alertTimer?.cancel();
    _customSecondsController.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  void _updateIntervalLabel(String? label) {
    if (label == null) return;
    setState(() {
      _selectedIntervalLabel = label;
      if (label != 'Custom seconds' && _intervalOptions.containsKey(label)) {
        _selectedInterval = _intervalOptions[label]!;
        _customSecondsController.clear();
      }
    });
  }

  void _updateCustomSeconds(String value) {
    final seconds = int.tryParse(value);
    if (seconds != null && seconds > 0) {
      setState(() {
        _selectedIntervalLabel = 'Custom seconds';
        _selectedInterval = Duration(seconds: seconds);
      });
    }
  }

  void _startAlerts() async {
    _alertTimer?.cancel();
    _alertTimer = Timer.periodic(_selectedInterval, (_) => _fireAlert());
    _nextAlertAt = DateTime.now().add(_selectedInterval);
    
    // Enable wakelock to keep device awake
    await WakelockPlus.enable();
    
    // Schedule background task for when app is backgrounded (Android/iOS only)
    if (Platform.isAndroid || Platform.isIOS) {
      await BackgroundTaskService.schedulePeriodicAlert(
        interval: _selectedInterval,
        beepCount: _selectedBeepCount,
      );
    }
    
    setState(() {
      _isRunning = true;
      _statusText = 'Alert active every ${_formatDuration(_selectedInterval)} with $_selectedBeepCount beep${_selectedBeepCount == 1 ? '' : 's'}';
    });
  }

  void _stopAlerts() async {
    _alertTimer?.cancel();
    _alertTimer = null;
    
    // Cancel background task (Android/iOS only)
    if (Platform.isAndroid || Platform.isIOS) {
      await BackgroundTaskService.cancelPeriodicAlert();
    }
    
    // Disable wakelock
    await WakelockPlus.disable();
    
    setState(() {
      _isRunning = false;
      _statusText = 'Alert stopped';
      _nextAlertAt = null;
    });
  }

  void _toggleAlerts() {
    if (_isRunning) {
      _stopAlerts();
    } else {
      _startAlerts();
    }
  }

  Future<void> _loadAlertsFromServer() async {
    try {
      final alerts = await AlertApiService.getAlerts();
      setState(() {
        _serverAlerts = alerts;
      });
    } catch (e) {
      // ignore errors for now; optional: show snackbar
    }
  }


  Future<void> _fireAlert() async {
    if (Platform.isAndroid || Platform.isIOS) {
      await NotificationService().showAlertNotification(
        beepCount: _selectedBeepCount,
        customTitle: 'Alert Me',
      );
    }

    setState(() {
      _statusText = 'Alert fired at ${_formatTime(DateTime.now())}';
      _nextAlertAt = DateTime.now().add(_selectedInterval);
    });
  }



  String _formatDuration(Duration duration) {
    if (duration.inMinutes >= 1) {
      return '${duration.inMinutes} ${duration.inMinutes == 1 ? 'minute' : 'minutes'}';
    }
    return '${duration.inSeconds} ${duration.inSeconds == 1 ? 'second' : 'seconds'}';
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}:${time.second.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = const Color(0xFF7C3AED);
    final secondaryAccent = const Color(0xFF5B21B6);
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Smart Alert Scheduler',
          style: GoogleFonts.poppins(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accentColor,
              secondaryAccent,
              const Color(0xFF6B21A8),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Status Card
                  _buildStatusCard(accentColor),
                  const SizedBox(height: 32),
                  
                  // Settings Section
                  Text(
                    'Alert Settings',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Interval Dropdown
                  _buildModernDropdown(
                    label: 'Interval',
                    value: _selectedIntervalLabel,
                    items: [
                      ..._intervalOptions.keys.toList(),
                      'Custom seconds',
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        _updateIntervalLabel(value);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  // Custom Seconds Input
                  _buildModernTextField(
                    controller: _customSecondsController,
                    label: 'Custom Seconds',
                    hint: 'e.g., 30',
                    onChanged: _updateCustomSeconds,
                  ),
                  const SizedBox(height: 16),
                  
                  // Beep Count Dropdown
                  _buildModernDropdown(
                    label: 'Beep Count',
                    value: '$_selectedBeepCount',
                    items: _beepCountOptions.map((c) => '$c').toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedBeepCount = int.parse(value);
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 32),
                  
                  // Main Action Button + Save to Server
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildMainButton(),
                      const SizedBox(height: 12),
                     
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCard(Color accentColor) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: accentColor.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Animated Status Indicator
          AnimatedOpacity(
            opacity: _isRunning ? 1.0 : 0.5,
            duration: const Duration(milliseconds: 500),
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isRunning ? Colors.green.withOpacity(0.3) : Colors.grey.withOpacity(0.2),
                border: Border.all(
                  color: _isRunning ? Colors.green : Colors.grey,
                  width: 2,
                ),
              ),
              child: Icon(
                _isRunning ? Icons.check_circle : Icons.pause_circle_outlined,
                color: _isRunning ? Colors.green : Colors.grey,
                size: 48,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _statusText,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _nextAlertAt == null
                ? 'No active alert'
                : 'Next alert: ${_formatTime(_nextAlertAt!)}',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernDropdown({
    required String label,
    required String value,
    required List<String> items,
    required Function(String?) onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.3), width: 1),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: DropdownButtonFormField<String>(
        value: value,
        isExpanded: true,
        decoration: InputDecoration(
          border: InputBorder.none,
          labelText: label,
          labelStyle: GoogleFonts.poppins(
            color: Colors.white70,
            fontSize: 14,
          ),
        ),
        dropdownColor: const Color(0xFF5B21B6),
        items: items
            .map(
              (item) => DropdownMenuItem(
                value: item,
                child: Text(
                  item,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 14,
                  ),
                ),
              ),
            )
            .toList(),
        onChanged: onChanged,
        icon: const Icon(Icons.expand_more, color: Colors.white70),
        style: GoogleFonts.poppins(color: Colors.white),
      ),
    );
  }

  Widget _buildModernTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required Function(String) onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.3), width: 1),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
        onChanged: onChanged,
        decoration: InputDecoration(
          border: InputBorder.none,
          labelText: label,
          hintText: hint,
          labelStyle: GoogleFonts.poppins(
            color: Colors.white70,
            fontSize: 14,
          ),
          hintStyle: GoogleFonts.poppins(
            color: Colors.white54,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildMainButton() {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: _isRunning ? Colors.green.withOpacity(0.4) : Colors.orange.withOpacity(0.4),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _toggleAlerts,
        style: ElevatedButton.styleFrom(
          backgroundColor: _isRunning ? Colors.green : Colors.orange,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        child: Text(
          _isRunning ? 'Stop Alert' : 'Start Alert',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
