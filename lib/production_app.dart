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
  int refreshGeneration = 0;
  bool followingToday = true;
  DateTime selectedDay = DateTime.now();
  DateTime get viewedDay => followingToday ? DateTime.now() : selectedDay;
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
    final generation = ++refreshGeneration;
    final day = viewedDay;
    try {
      final rows = await database!.todayHabits(day);
      if (mounted && generation == refreshGeneration) {
        setState(() {
          items = rows;
          loading = false;
          error = null;
        });
      }
    } catch (_) {
      if (mounted && generation == refreshGeneration) {
        setState(() {
          loading = false;
          error = 'Could not load your habits.';
        });
      }
    }
  }

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final chosen = await showDatePicker(
      context: context,
      initialDate: viewedDay,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (chosen == null || !mounted) return;
    setState(() {
      selectedDay = chosen;
      followingToday = HabitDate.key(chosen) == HabitDate.key(now);
    });
    await _refresh();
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
        kind: draft.kind,
        target: draft.target,
        unit: draft.unit,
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
    final day = viewedDay;
    try {
      final tz = await const MethodChannel('englishbd.habit.preview')
          .invokeMethod<String>('timezoneId');
      if (tz == null || tz.isEmpty) throw StateError('Timezone unavailable');
      await database!.setCompleted(
        habitId: item['id']! as int,
        localDay: day,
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

  String _formatAmount(num value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();

  Future<void> _adjust(Map<String, Object?> item, double delta) async {
    final day = viewedDay;
    try {
      final tz = await const MethodChannel('englishbd.habit.preview')
          .invokeMethod<String>('timezoneId');
      if (tz == null || tz.isEmpty) throw StateError('Timezone unavailable');
      await database!.adjustProgress(
        habitId: item['id']! as int,
        localDay: day,
        timezoneId: tz,
        delta: delta,
      );
      await _refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update progress.')),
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

  Future<void> _rename(Map<String, Object?> item) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(initialName: item['name']! as String),
    );
    if (name == null || !mounted) return;
    try {
      await database!.renameHabit(item['id']! as int, name);
      await _refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a valid habit name.')),
        );
      }
    }
  }

  Future<void> _delete(Map<String, Object?> item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete habit?'),
        content: const Text(
          'This permanently deletes the habit and its local history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await database!.deleteHabit(item['id']! as int);
      await _refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not delete this habit.')),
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
    final now = viewedDay;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Habit Tracker'),
        actions: [
          IconButton(
            tooltip: 'Choose date',
            onPressed: database == null ? null : _chooseDate,
            icon: const Icon(Icons.calendar_month_outlined),
          ),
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
                        followingToday ? 'Today' : 'History',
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
                            leading:
                                item['kind'] == 'count' ||
                                    item['kind'] == 'duration'
                                ? null
                                : Semantics(
                                    label: 'Complete ${item['name']}',
                                    child: Checkbox(
                                      value: (item['completed'] as int) == 1,
                                      onChanged: (value) =>
                                          _toggle(item, value ?? false),
                                    ),
                                  ),
                            subtitle:
                                item['kind'] == 'count' ||
                                    item['kind'] == 'duration'
                                ? Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      IconButton(
                                        tooltip: 'Decrease progress',
                                        onPressed: () => _adjust(item, -1),
                                        icon: const Icon(
                                          Icons.remove_circle_outline,
                                        ),
                                      ),
                                      Text(
                                        '${_formatAmount(item['amount'] as num)} / ${_formatAmount(item['target'] as num)} ${item['unit']}',
                                      ),
                                      IconButton(
                                        tooltip: 'Increase progress',
                                        onPressed: () => _adjust(item, 1),
                                        icon: const Icon(
                                          Icons.add_circle_outline,
                                        ),
                                      ),
                                    ],
                                  )
                                : null,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Archive habit',
                                  icon: const Icon(Icons.archive_outlined),
                                  onPressed: () => _archive(item),
                                ),
                                PopupMenuButton<String>(
                                  tooltip: 'More habit options',
                                  onSelected: (choice) {
                                    if (choice == 'rename') _rename(item);
                                    if (choice == 'delete') _delete(item);
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'rename',
                                      child: Text('Rename'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Delete'),
                                    ),
                                  ],
                                ),
                              ],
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
  const _HabitDraft(
    this.name,
    this.weekdaysMask,
    this.kind,
    this.target,
    this.unit,
  );
  final String name;
  final int weekdaysMask;
  final String kind;
  final double target;
  final String unit;
}

class _CreateHabitDialog extends StatefulWidget {
  const _CreateHabitDialog();
  @override
  State<_CreateHabitDialog> createState() => _CreateHabitDialogState();
}

class _CreateHabitDialogState extends State<_CreateHabitDialog> {
  final controller = TextEditingController();
  final targetController = TextEditingController(text: '1');
  int weekdaysMask = 127;
  String kind = 'simple';
  bool invalidTarget = false;
  @override
  void dispose() {
    controller.dispose();
    targetController.dispose();
    super.dispose();
  }

  void submit() {
    final measured = kind == 'count' || kind == 'duration';
    final target = measured ? double.tryParse(targetController.text) : 1.0;
    if (target == null || !target.isFinite || target <= 0 || target > 1000000) {
      setState(() => invalidTarget = true);
      return;
    }
    if (weekdaysMask != 0) {
      Navigator.pop(
        context,
        _HabitDraft(
          controller.text,
          weekdaysMask,
          kind,
          target,
          kind == 'duration'
              ? 'minutes'
              : kind == 'count'
              ? 'times'
              : '',
        ),
      );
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
          DropdownButtonFormField<String>(
            initialValue: kind,
            decoration: const InputDecoration(labelText: 'Habit type'),
            items: const [
              DropdownMenuItem(value: 'simple', child: Text('Yes / no')),
              DropdownMenuItem(value: 'count', child: Text('Count')),
              DropdownMenuItem(value: 'duration', child: Text('Duration')),
              DropdownMenuItem(value: 'avoid', child: Text('Avoidance')),
            ],
            onChanged: (value) => setState(() {
              kind = value ?? 'simple';
              invalidTarget = false;
            }),
          ),
          if (kind == 'count' || kind == 'duration')
            TextField(
              controller: targetController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: kind == 'duration'
                    ? 'Target minutes'
                    : 'Target count',
                errorText: invalidTarget
                    ? 'Enter a number greater than zero.'
                    : null,
              ),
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

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initialName});
  final String initialName;
  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController controller = TextEditingController(
    text: widget.initialName,
  );
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Rename habit'),
    content: TextField(
      controller: controller,
      autofocus: true,
      maxLength: 120,
      decoration: const InputDecoration(labelText: 'Habit name'),
      onSubmitted: (value) => Navigator.pop(context, value),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, controller.text),
        child: const Text('Save'),
      ),
    ],
  );
}
