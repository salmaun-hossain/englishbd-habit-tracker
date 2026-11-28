import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/storage/habit_database.dart';
import 'features/habits/habit_engine.dart';

/// Early offline functionality, not a release candidate.
class HabitApp extends StatelessWidget {
  const HabitApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Habit Tracker',
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff1f7969)),
    ),
    darkTheme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff61b7a2),
        brightness: Brightness.dark,
      ),
    ),
    home: const TodayPage(),
  );
}

class TodayPage extends StatefulWidget {
  const TodayPage({super.key, this.databaseOverride});
  final HabitDatabase? databaseOverride;
  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> with WidgetsBindingObserver {
  HabitDatabase? database;
  List<Map<String, Object?>> items = [];
  String? error;
  bool loading = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && database != null) _refresh();
  }

  Future<void> _open() async {
    try {
      final opened = widget.databaseOverride ?? await HabitDatabase.open();
      if (!mounted) {
        await opened.close();
        return;
      }
      database = opened;
      await _refresh();
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          error = 'Could not open local data. Please try again.';
        });
      }
    }
  }

  Future<void> _refresh() async {
    try {
      final rows = await database!.todayHabits(DateTime.now());
      if (mounted) {
        setState(() {
          items = rows;
          loading = false;
          error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          error = 'Could not load your habits.';
        });
      }
    }
  }

  Future<void> _add() async {
    final draft = await showDialog<_HabitDraft>(
      context: context,
      builder: (_) => const _CreateHabitDialog(),
    );
    if (draft == null || !mounted) return;
    if (draft.name.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Enter a habit name.')));
      return;
    }
    try {
      await database!.createHabit(
        name: draft.name,
        localDate: HabitDate.key(DateTime.now()),
        weekdaysMask: draft.weekdaysMask,
      );
      await _refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not create this habit.')),
        );
      }
    }
  }

  Future<void> _toggle(Map<String, Object?> item, bool completed) async {
    try {
      final tz = await const MethodChannel('englishbd.habit.preview')
          .invokeMethod<String>('timezoneId');
      if (tz == null || tz.isEmpty) throw StateError('Timezone unavailable');
      await database!.setCompleted(
        habitId: item['id']! as int,
        localDay: DateTime.now(),
        timezoneId: tz,
        completed: completed,
      );
      await _refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update this habit.')),
        );
      }
    }
  }

  Future<void> _archive(Map<String, Object?> item) async {
    try {
      await database!.setArchived(item['id']! as int, true);
      await _refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not archive this habit.')),
        );
      }
    }
  }

  Future<void> _showArchived() async {
    try {
      final archived = await database!.archivedHabits();
      if (!mounted) return;
      final id = await showDialog<int>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Archived habits'),
          content: SizedBox(
            width: double.maxFinite,
            child: archived.isEmpty
                ? const Text('No archived habits.')
                : SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final habit in archived)
                          ListTile(
                            title: Text(habit['name']! as String),
                            trailing: TextButton(
                              onPressed: () =>
                                  Navigator.pop(context, habit['id']! as int),
                              child: const Text('Restore'),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      if (id != null) {
        await database!.setArchived(id, false);
        await _refresh();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load archived habits.')),
        );
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    database?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Habit Tracker'),
        actions: [
          IconButton(
            tooltip: 'Archived habits',
            onPressed: database == null ? null : _showArchived,
            icon: const Icon(Icons.inventory_2_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(error!),
                        TextButton(
                          onPressed: database == null ? _open : _refresh,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Text(
                        'Today',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      Text(
                        HabitDate.key(now),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 20),
                      if (items.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 36),
                          child: Text(
                            'No habits scheduled today. Create one to get started.',
                          ),
                        ),
                      for (final item in items)
                        Card(
                          child: ListTile(
                            title: Text(item['name']! as String),
                            leading: Semantics(
                              label: 'Complete ${item['name']}',
                              child: Checkbox(
                                value: (item['completed'] as int) == 1,
                                onChanged: (value) =>
                                    _toggle(item, value ?? false),
                              ),
                            ),
                            trailing: IconButton(
                              tooltip: 'Archive habit',
                              icon: const Icon(Icons.archive_outlined),
                              onPressed: () => _archive(item),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ),
      floatingActionButton: database == null
          ? null
          : FloatingActionButton.extended(
              onPressed: _add,
              icon: const Icon(Icons.add),
              label: const Text('Create habit'),
            ),
    );
  }
}

class _HabitDraft {
  const _HabitDraft(this.name, this.weekdaysMask);
  final String name;
  final int weekdaysMask;
}

class _CreateHabitDialog extends StatefulWidget {
  const _CreateHabitDialog();
  @override
  State<_CreateHabitDialog> createState() => _CreateHabitDialogState();
}

class _CreateHabitDialogState extends State<_CreateHabitDialog> {
  final controller = TextEditingController();
  int weekdaysMask = 127;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void submit() {
    if (weekdaysMask != 0) {
      Navigator.pop(context, _HabitDraft(controller.text, weekdaysMask));
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Create a habit'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: controller,
            autofocus: true,
            maxLength: 120,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Habit name'),
            onSubmitted: (_) => submit(),
          ),
          const SizedBox(height: 12),
          const Text('Repeat on'),
          Wrap(
            spacing: 6,
            children: [
              for (var i = 0; i < 7; i++)
                FilterChip(
                  label: Text(['M', 'T', 'W', 'T', 'F', 'S', 'S'][i]),
                  selected: (weekdaysMask & (1 << i)) != 0,
                  onSelected: (_) => setState(() => weekdaysMask ^= 1 << i),
                ),
            ],
          ),
          if (weekdaysMask == 0) const Text('Select at least one day.'),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: weekdaysMask == 0 ? null : submit,
        child: const Text('Create'),
      ),
    ],
  );
}
