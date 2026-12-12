import 'package:flutter/material.dart';
import '../services/shoanime_api.dart';
import '../services/shoanime_storage.dart';

class SettingsScreen extends StatefulWidget {
  final ShoanimeApi api;
  final ShoanimeStorage storage;
  final ValueChanged<String> onBackendUrlChanged;

  const SettingsScreen({
    super.key,
    required this.api,
    required this.storage,
    required this.onBackendUrlChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _urlController;
  bool _testing = false;
  String? _statusMessage;
  bool _statusSuccess = false;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.api.baseUrl);
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _saveAndTest() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;

    setState(() {
      _testing = true;
      _statusMessage = null;
    });

    await widget.storage.setBackendUrl(url);
    widget.onBackendUrlChanged(url);

    try {
      final ok = await widget.api.checkHealth();
      if (!mounted) return;
      setState(() {
        _testing = false;
        _statusSuccess = ok;
        _statusMessage = ok
            ? 'Terhubung ke backend Shoanime!'
            : 'Server merespons, tetapi status bukan OK.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _testing = false;
        _statusSuccess = false;
        _statusMessage = 'Gagal terhubung: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'URL Backend HiAnime (Shoanime)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Gunakan http://10.0.2.2:4000 untuk Android Emulator, '
            'IP LAN komputer (mis. http://192.168.1.10:4000) untuk HP Android 10+, '
            'atau URL server Render/Railway/VPS kamu.',
            style: TextStyle(color: Colors.white60, fontSize: 13),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _urlController,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: 'Backend Base URL',
              hintText: 'http://192.168.1.10:4000',
              filled: true,
              fillColor: const Color(0xFF1A1A26),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _testing ? null : _saveAndTest,
            icon: _testing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_circle_outline),
            label: Text(_testing ? 'Menguji Koneksi...' : 'Simpan & Tes Koneksi'),
          ),
          if (_statusMessage != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _statusSuccess
                    ? Colors.green.withOpacity(0.15)
                    : Colors.red.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _statusSuccess ? Colors.green : Colors.redAccent,
                ),
              ),
              child: Text(_statusMessage!),
            ),
          ],
          const SizedBox(height: 28),
          const Divider(),
          const SizedBox(height: 12),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.android, color: Color(0xFFE11D48)),
            title: Text('Shoanime v1.0.0'),
            subtitle: Text('Target: Android 10+ (API 29+) • Backend: aniwatch'),
          ),
        ],
      ),
    );
  }
}
