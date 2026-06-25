import 'dart:async';
import 'package:flutter/material.dart';
import 'storage.dart';
import 'tracker.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await Storage.open();
  runApp(HabitApp(tracker: HomeTracker(storage)));
}

class HabitApp extends StatelessWidget {
  final HomeTracker tracker;
  const HabitApp({super.key, required this.tracker});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Habit Home Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: HomePage(tracker: tracker),
    );
  }
}

class HomePage extends StatefulWidget {
  final HomeTracker tracker;
  const HomePage({super.key, required this.tracker});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Tick once a second so the live "today at home" counter advances.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _fmt(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    return '${h}h ${m.toString().padLeft(2, '0')}m ${s.toString().padLeft(2, '0')}s';
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _setHome() async {
    final t = widget.tracker;
    if (!await t.ensurePermission()) {
      _toast('Location permission needed. Best results with "Allow all the time".');
      return;
    }
    await t.setCurrentAsHome();
    _toast('Home set to your current location.');
  }

  Future<void> _toggle() async {
    final t = widget.tracker;
    if (t.running) {
      await t.stop();
      return;
    }
    if (t.storage.home == null) {
      _toast('Set your home location first.');
      return;
    }
    if (!await t.ensurePermission()) {
      _toast('Location permission needed.');
      return;
    }
    await t.start();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tracker;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Habit Home Tracker')),
      body: ListenableBuilder(
        listenable: t,
        builder: (context, _) {
          final hasHome = t.storage.home != null;
          final recent = t.storage.recent();

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Today at home', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text(_fmt(t.todaySeconds),
                          style: theme.textTheme.displaySmall),
                      const SizedBox(height: 12),
                      Row(children: [
                        Icon(t.isHome ? Icons.home : Icons.directions_walk,
                            color: t.isHome ? Colors.teal : Colors.grey),
                        const SizedBox(width: 8),
                        Text(t.running
                            ? (t.isHome ? 'You are home' : 'You are away')
                            : 'Tracking stopped'),
                      ]),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _setHome,
                    icon: const Icon(Icons.my_location),
                    label: Text(hasHome ? 'Reset home' : 'Set home'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: _toggle,
                    icon: Icon(t.running ? Icons.stop : Icons.play_arrow),
                    label: Text(t.running ? 'Stop' : 'Start'),
                  ),
                ),
              ]),
              const SizedBox(height: 24),
              Text('Recent days', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              if (recent.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('No data yet. Set home, then press Start.'),
                )
              else
                ...recent.map((e) => ListTile(
                      dense: true,
                      leading: const Icon(Icons.calendar_today),
                      title: Text(e.key),
                      trailing: Text(_fmt(e.value)),
                    )),
            ],
          );
        },
      ),
    );
  }
}
