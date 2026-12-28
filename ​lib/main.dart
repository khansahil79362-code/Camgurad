import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:sensors_plus/sensors_plus.dart';

void main() {
  runApp(const CamGuardApp());
}

class CamGuardApp extends StatelessWidget {
  const CamGuardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CamGuard Detector',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B0F19),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00E5FF),
          secondary: Color(0xFFFF1744),
        ),
      ),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    EmfScannerScreen(),
    WifiScannerScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        backgroundColor: const Color(0xFF111625),
        selectedItemColor: const Color(0xFF00E5FF),
        unselectedItemColor: Colors.white54,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.radar),
            label: 'EMF Detector',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.wifi_find),
            label: 'Wi-Fi Scanner',
          ),
        ],
      ),
    );
  }
}

class EmfScannerScreen extends StatefulWidget {
  const EmfScannerScreen({super.key});

  @override
  State<EmfScannerScreen> createState() => _EmfScannerScreenState();
}

class _EmfScannerScreenState extends State<EmfScannerScreen> {
  StreamSubscription<MagnetometerEvent>? _magnetometerSub;

  double _x = 0.0, _y = 0.0, _z = 0.0;
  double _totalUt = 0.0;
  double _alertThreshold = 80.0;
  bool _isAlertActive = false;
  DateTime _lastAlertTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _startListening();
  }

  void _startListening() {
    _magnetometerSub = magnetometerEventStream().listen(
      (MagnetometerEvent event) {
        final double magnitude = sqrt(
          (event.x * event.x) + (event.y * event.y) + (event.z * event.z),
        );

        final bool highEmf = magnitude >= _alertThreshold;

        setState(() {
          _x = event.x;
          _y = event.y;
          _z = event.z;
          _totalUt = magnitude;
          _isAlertActive = highEmf;
        });

        if (highEmf &&
            DateTime.now().difference(_lastAlertTime).inMilliseconds > 400) {
          _lastAlertTime = DateTime.now();
          HapticFeedback.heavyImpact();
          SystemSound.play(SystemSoundType.alert);
        }
      },
      onError: (e) => debugPrint('Magnetometer error: $e'),
    );
  }

  @override
  void dispose() {
    _magnetometerSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color statusColor = _isAlertActive
        ? const Color(0xFFFF1744)
        : (_totalUt > _alertThreshold * 0.75
            ? Colors.amber
            : const Color(0xFF00E676));

    final String statusText = _isAlertActive
        ? 'HIGH EMF ALERT! Check closely'
        : (_totalUt > _alertThreshold * 0.75
            ? 'Slight interference detected'
            : 'Safe / Normal Reading');

    return Scaffold(
      appBar: AppBar(
        title: const Text('CamGuard • EMF Detector'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: statusColor.withOpacity(0.1),
                border: Border.all(color: statusColor, width: 6),
                boxShadow: _isAlertActive
                    ? [
                        BoxShadow(
                          color: statusColor.withOpacity(0.5),
                          blurRadius: 30,
                          spreadRadius: 5,
                        )
                      ]
                    : [],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _totalUt.toStringAsFixed(1),
                    style: TextStyle(
                      fontSize: 52,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                  const Text(
                    'µT (microtesla)',
                    style: TextStyle(fontSize: 14, color: Colors.white70),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: statusColor.withOpacity(0.6)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _isAlertActive
                        ? Icons.warning_amber_rounded
                        : Icons.shield_outlined,
                    color: statusColor,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    statusText,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _axisCard('X', _x),
                _axisCard('Y', _y),
                _axisCard('Z', _z),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Alert Limit: ${_alertThreshold.toInt()} µT',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
                Slider(
                  value: _alertThreshold,
                  min: 60,
                  max: 150,
                  divisions: 18,
                  activeColor: statusColor,
                  onChanged: (val) => setState(() => _alertThreshold = val),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _axisCard(String label, double value) {
    return Container(
      width: 90,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF161C2C),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(color: Colors.white54)),
          const SizedBox(height: 4),
          Text(
            value.toStringAsFixed(1),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ],
      ),
    );
  }
}

class FoundDevice {
  final String ip;
  final List<int> openPorts;

  FoundDevice({required this.ip, required this.openPorts});

  bool get isSuspicious =>
      openPorts.contains(554) ||
      openPorts.contains(8554) ||
      openPorts.contains(8080);
}

class WifiScannerScreen extends StatefulWidget {
  const WifiScannerScreen({super.key});

  @override
  State<WifiScannerScreen> createState() => _WifiScannerScreenState();
}

class _WifiScannerScreenState extends State<WifiScannerScreen> {
  final NetworkInfo _networkInfo = NetworkInfo();
  final List<int> _targetPorts = [554, 8080, 80, 8554];

  bool _isScanning = false;
  double _progress = 0.0;
  String _myIp = 'Detecting...';
  String _statusMessage = 'Wi-Fi se connect hokar Scan dabayein.';
  final List<FoundDevice> _devices = [];

  Future<void> _startNetworkScan() async {
    setState(() {
      _isScanning = true;
      _progress = 0.0;
      _devices.clear();
      _statusMessage = 'Local Wi-Fi IP check ho raha hai...';
    });

    final String? wifiIP = await _networkInfo.getWifiIP();
    if (wifiIP == null || !wifiIP.contains('.')) {
      setState(() {
        _isScanning = false;
        _myIp = 'Not Connected';
        _statusMessage = 'Pehle phone ko kisi Wi-Fi network se connect karein.';
      });
      return;
    }

    final String subnet = wifiIP.substring(0, wifiIP.lastIndexOf('.'));
    setState(() {
      _myIp = wifiIP;
      _statusMessage =
          'Scanning $subnet.1 –$subnet.254 (Ports: 554, 8080, 80, 8554)...';
    });

    int scanned = 0;
    const int batchSize = 25;

    for (int start = 1; start <= 254; start += batchSize) {
      if (!mounted) return;
      final List<Future<void>> batchFutures = [];

      for (int i = start; i < start + batchSize && i <= 254; i++) {
        final String ip = '$subnet.$i';
        batchFutures.add(_checkHost(ip).then((device) {
          scanned++;
          if (mounted) {
            setState(() {
              _progress = scanned / 254.0;
              if (device != null) {
                _devices.add(device);
                if (device.isSuspicious) {
                  HapticFeedback.heavyImpact();
                }
              }
            });
          }
        }));
      }

      await Future.wait(batchFutures);
    }

    if (!mounted) return;
    setState(() {
      _isScanning = false;
      final suspiciousCount = _devices.where((d) => d.isSuspicious).length;
      _statusMessage = _devices.isEmpty
          ? 'Scan complete: Koi camera port open nahi mila.'
          : 'Scan complete: ${_devices.length} device mile ($suspiciousCount suspicious).';
    });
  }

  Future<FoundDevice?> _checkHost(String ip) async {
    final List<int> openPorts = [];
    for (final port in _targetPorts) {
      try {
        final socket = await Socket.connect(
          ip,
          port,
          timeout: const Duration(milliseconds: 220),
        );
        openPorts.add(port);
        socket.destroy();
      } catch (_) {
        // Port closed or unreachable
      }
    }
    if (openPorts.isNotEmpty) {
      return FoundDevice(ip: ip, openPorts: openPorts);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CamGuard • Wi-Fi Scanner'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF161C2C),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your IP: $_myIp',
                    style: const TextStyle(
                      color: Color(0xFF00E5FF),
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _statusMessage,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  if (_isScanning) ...[
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: _progress,
                      backgroundColor: Colors.white12,
                      color: const Color(0xFF00E5FF),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              
