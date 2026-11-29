import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_adb/adb_connection.dart';
import 'package:flutter_adb/adb_crypto.dart';
import 'package:flutter_adb/adb_stream.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Instant Remote Pro',
      debugShowCheckedModeBanner: false,
      darkTheme: ThemeData.dark(),
      themeMode: ThemeMode.dark,
      home: const RemoteScreen(),
    );
  }
}

class RemoteScreen extends StatefulWidget {
  const RemoteScreen({super.key});

  @override
  State<RemoteScreen> createState() => _RemoteScreenState();
}

class _RemoteScreenState extends State<RemoteScreen> {
  final TextEditingController _ipController = TextEditingController();
  late final AdbCrypto _crypto;

  AdbConnection? _connection;
  AdbStream? _shell;
  StreamSubscription<bool>? _connSub;

  bool _isConnected = false;
  bool _isConnecting = false;
  String _status = 'Disconnected';

  @override
  void initState() {
    super.initState();
    _crypto = AdbCrypto(adbKeyName: 'instant-remote-pro@flutter');
    _loadAndFastConnect();
  }

  Future<void> _loadAndFastConnect() async {
    final prefs = await SharedPreferences.getInstance();
    final savedIP = prefs.getString('cached_fire_tv_ip');
    if (savedIP != null && savedIP.isNotEmpty) {
      _ipController.text = savedIP;
      await _connectToFireTv(savedIP);
    }
  }

  Future<void> _disconnectExisting() async {
    await _connSub?.cancel();
    _connSub = null;
    try {
      await _shell?.sendClose();
    } catch (_) {}
    _shell = null;
    try {
      await _connection?.disconnect();
    } catch (_) {}
    _connection = null;
  }

  Future<void> _connectToFireTv(String rawIp) async {
    final ip = rawIp.trim();
    if (ip.isEmpty) {
      setState(() {
        _isConnected = false;
        _status = 'Please enter a valid Fire TV IP address.';
      });
      return;
    }

    if (_isConnecting) return;

    setState(() {
      _isConnecting = true;
      _isConnected = false;
      _status = 'Connecting via ADB... (Check TV for Allow prompt)';
    });

    await _disconnectExisting();

    try {
      final connection = AdbConnection(ip, 5555, _crypto);
      _connection = connection;

      _connSub = connection.onConnectionChanged.listen((connected) {
        if (!mounted) return;
        setState(() {
          _isConnected = connected;
          if (!connected && !_isConnecting) {
            _status = 'Disconnected';
          }
        });
      });

      final connected = await connection.connect();
      if (!connected) {
        throw Exception('ADB handshake rejected or timed out.');
      }

      // Keep a persistent shell stream open for low-latency key events.
      _shell = await connection.openShell();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cached_fire_tv_ip', ip);

      if (!mounted) return;
      setState(() {
        _isConnected = true;
        _isConnecting = false;
        _status = 'Connected to Fire TV ($ip)';
      });
    } catch (e) {
      await _disconnectExisting();
      if (!mounted) return;
      setState(() {
        _isConnected = false;
        _isConnecting = false;
        _status = 'Connection failed. Check IP, Wi-Fi, and ADB Debugging.';
      });
    }
  }

  Future<void> _sendAdbCommand(int keycode) async {
    if (_shell == null || !_isConnected) return;
    try {
      await _shell!.writeString('input keyevent $keycode\n');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isConnected = false;
        _status = 'Connection lost. Tap the bolt icon to reconnect.';
      });
    }
  }

  Widget _buildRemoteButton(String label, int keycode, {Color? color}) {
    return InkWell(
      onTap: _isConnected ? () => _sendAdbCommand(keycode) : null,
      borderRadius: BorderRadius.circular(40),
      child: Opacity(
        opacity: _isConnected ? 1.0 : 0.45,
        child: Container(
          decoration: BoxDecoration(
            color: color ?? Colors.grey[900],
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text('Instant Remote Pro'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            TextField(
              controller: _ipController,
              decoration: InputDecoration(
                labelText: 'Fire TV IP Address',
                hintText: '192.168.1.45',
                suffixIcon: IconButton(
                  icon: _isConnecting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.flash_on),
                  onPressed: _isConnecting
                      ? null
                      : () => _connectToFireTv(_ipController.text),
                ),
              ),
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.done,
              onSubmitted: (value) => _connectToFireTv(value),
            ),
            const SizedBox(height: 10),
            Text(
              _status,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _isConnected
                    ? Colors.green
                    : (_isConnecting ? Colors.amber : Colors.red),
              ),
            ),
            const SizedBox(height: 30),
            Expanded(
              child: GridView.count(
                crossAxisCount: 3,
                mainAxisSpacing: 20,
                crossAxisSpacing: 20,
                children: [
                  _buildRemoteButton('BACK', 4),
                  _buildRemoteButton('▲', 19, color: Colors.grey[850]),
                  _buildRemoteButton('MENU', 82),
                  _buildRemoteButton('◀', 21, color: Colors.grey[850]),
                  _buildRemoteButton('OK', 23, color: Colors.orange[800]),
                  _buildRemoteButton('▶', 22, color: Colors.grey[850]),
                  const SizedBox.shrink(),
                  _buildRemoteButton('▼', 20, color: Colors.grey[850]),
                  const SizedBox.shrink(),
                  _buildRemoteButton('HOME', 3),
                  const SizedBox.shrink(),
                  // KEYCODE_MEDIA_PLAY_PAUSE = 85 (122 is KEYCODE_MOVE_HOME)
                  _buildRemoteButton('PLAY', 85),
                  _buildRemoteButton('VOL -', 25, color: Colors.blueAccent),
                  const SizedBox.shrink(),
                  _buildRemoteButton('VOL +', 24, color: Colors.blueAccent),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _ipController.dispose();
    _disconnectExisting();
    super.dispose();
  }
}
