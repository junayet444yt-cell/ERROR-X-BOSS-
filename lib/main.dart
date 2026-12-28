import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(const MonitorApp());

class MonitorApp extends StatelessWidget {
  const MonitorApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Device Security Monitor',
    theme: ThemeData(colorSchemeSeed: const Color(0xff2878d0), useMaterial3: true),
    home: const Dashboard(),
  );
}

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  static const channel = MethodChannel('com.errorxboss/anti_root_monitor/security');
  Map<String, dynamic> report = {};
  String error = '';
  bool loading = false;

  Future<void> scan() async {
    setState(() { loading = true; error = ''; });
    try {
      final r = await channel.invokeMapMethod<String, dynamic>('scanDevice');
      setState(() => report = r ?? {});
    } on PlatformException catch (e) {
      setState(() => error = e.message ?? 'Scan failed');
    } finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> openUsageAccess() async {
    try { await channel.invokeMethod('openUsageAccess'); }
    on PlatformException catch (e) { setState(() => error = e.message ?? 'Could not open settings'); }
  }

  @override
  void initState() { super.initState(); scan(); }

  @override
  Widget build(BuildContext context) {
    final root = report['rootDetected'] == true;
    final items = (report['indicators'] as List?)?.cast<String>() ?? [];
    final events = (report['usageEvents'] as List?)?.cast<String>() ?? [];
    return Scaffold(
      appBar: AppBar(title: const Text('Device Security Monitor'), actions: [
        IconButton(onPressed: loading ? null : scan, icon: const Icon(Icons.refresh))
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('ROOT / SYSTEM INTEGRITY', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Row(children: [
            Icon(root ? Icons.warning_amber_rounded : Icons.shield_outlined, color: root ? Colors.red : Colors.green, size: 32),
            const SizedBox(width: 10),
            Expanded(child: Text(loading ? 'Scanning…' : (root ? 'Root indicators detected' : 'No known root indicators found'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600))),
          ]),
          const SizedBox(height: 8),
          const Text('Heuristic only: hidden or temporary root may evade detection.', style: TextStyle(color: Colors.grey)),
        ]))),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('DETECTION DETAILS', style: TextStyle(fontWeight: FontWeight.bold)),
          if (items.isEmpty) const Text('No indicators reported.')
          else ...items.map((s) => ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: const Icon(Icons.info_outline), title: Text(s))),
        ]))),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('APP ACTIVITY — USER ENABLED', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text('Grant Usage Access manually to see Android-provided foreground app events.'),
          OutlinedButton.icon(onPressed: openUsageAccess, icon: const Icon(Icons.settings), label: const Text('Open Usage Access settings')),
          if (events.isEmpty) const Text('No events available. Grant access, then scan again.')
          else ...events.map((s) => ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: const Icon(Icons.apps), title: Text(s))),
        ]))),
        if (error.isNotEmpty) Text(error, style: const TextStyle(color: Colors.red)),
        const Padding(padding: EdgeInsets.only(top: 8), child: Text('Panel detection is not claimed: Android apps cannot reliably inspect another app’s private memory or files. Add only verified indicators.', style: TextStyle(color: Colors.grey))),
      ]),
      floatingActionButton: FloatingActionButton.extended(onPressed: loading ? null : scan, icon: const Icon(Icons.radar), label: const Text('Scan now')),
    );
  }
}
