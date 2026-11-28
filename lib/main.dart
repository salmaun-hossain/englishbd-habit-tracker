import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'production_app.dart';

void main() => runApp(
  const bool.fromEnvironment('HABIT_PREVIEW')
      ? const HabitPreview()
      : const HabitApp(),
);

// Design prototype only: all examples are fictional and held in memory.
class HabitPreview extends StatefulWidget {
  const HabitPreview({super.key});
  @override
  State<HabitPreview> createState() => _HabitPreviewState();
}

class _HabitPreviewState extends State<HabitPreview> {
  String screen = 'home', concept = 'a';
  bool dark = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final v = await const MethodChannel('englishbd.habit.preview')
          .invokeMapMethod<String, dynamic>('preview');
      if (mounted && v != null) {
        setState(() {
          screen = v['screen'] as String? ?? 'home';
          concept = v['concept'] as String? ?? 'a';
          dark = v['dark'] as bool? ?? false;
        });
      }
    } on PlatformException catch (_) {
    } on MissingPluginException catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final colors =
        ColorScheme.fromSeed(
          seedColor: const Color(0xff1f7969),
          brightness: dark ? Brightness.dark : Brightness.light,
        ).copyWith(
          primary: dark ? const Color(0xff61b7a2) : const Color(0xff1f7969),
          onPrimary: dark ? const Color(0xff0e241f) : const Color(0xfffcfcfa),
          surface: dark ? const Color(0xff121d1a) : const Color(0xfff3f2ed),
          onSurface: dark ? const Color(0xffe6edeb) : const Color(0xff242e2b),
        );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Habit Tracker preview',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colors,
        scaffoldBackgroundColor: colors.surface,
        fontFamily: 'Roboto',
      ),
      home: PreviewScreen(
        screen: screen,
        concept: concept,
        dark: dark,
        onScreen: (s) => setState(() => screen = s),
        onTheme: () => setState(() => dark = !dark),
      ),
    );
  }
}

class PreviewScreen extends StatefulWidget {
  const PreviewScreen({
    super.key,
    required this.screen,
    required this.concept,
    required this.dark,
    required this.onScreen,
    required this.onTheme,
  });
  final String screen, concept;
  final bool dark;
  final ValueChanged<String> onScreen;
  final VoidCallback onTheme;
  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  bool completed = false;
  int tab = 0;
  Color get ink => Theme.of(context).colorScheme.onSurface;
  Color get teal => Theme.of(context).colorScheme.primary;
  Color get card =>
      widget.dark ? const Color(0xff1b2724) : const Color(0xfffefdfb);
  Color get muted =>
      widget.dark ? const Color(0xffa5b4af) : const Color(0xff687671);
  Widget label(
    String text, {
    double size = 14,
    Color? color,
    FontWeight weight = FontWeight.w500,
  }) => Text(
    text,
    style: TextStyle(
      fontSize: size,
      color: color ?? ink,
      fontWeight: weight,
      height: 1.25,
    ),
  );
  Widget panel(
    Widget child, {
    Color? color,
    EdgeInsets padding = const EdgeInsets.all(18),
  }) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color ?? card,
      borderRadius: BorderRadius.circular(widget.concept == 'c' ? 12 : 18),
      border: Border.all(
        color: widget.dark ? const Color(0xff34423d) : const Color(0xffe4e1d8),
      ),
    ),
    child: child,
  );
  Widget section(String title, {String? trailing}) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 10),
    child: Row(
      children: [
        Expanded(child: label(title, size: 17, weight: FontWeight.w700)),
        if (trailing != null)
          label(trailing, size: 12, color: teal, weight: FontWeight.w700),
      ],
    ),
  );
  Widget habit(
    String title,
    String detail,
    IconData icon, {
    bool done = false,
    VoidCallback? onTap,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: panel(
      Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: teal.withValues(alpha: .11),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: teal, size: 21),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                label(title, weight: FontWeight.w700),
                const SizedBox(height: 3),
                label(detail, size: 12, color: muted),
              ],
            ),
          ),
          IconButton(
            tooltip: done ? 'Completed' : 'Mark complete',
            onPressed: onTap ?? () => setState(() => completed = !completed),
            icon: Icon(
              done ? Icons.check_circle : Icons.circle_outlined,
              color: done ? teal : muted,
            ),
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(
        horizontal: 14,
        vertical: widget.concept == 'c' ? 0 : 8,
      ),
    ),
  );
  Widget button(String title, VoidCallback onPressed, {IconData? icon}) =>
      SizedBox(
        width: double.infinity,
        height: 50,
        child: FilledButton.icon(
          onPressed: onPressed,
          icon: Icon(icon ?? Icons.add),
          label: Text(title),
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      );
  Widget chip(String text, {bool active = false}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
    decoration: BoxDecoration(
      color: active ? teal.withValues(alpha: .14) : card,
      borderRadius: BorderRadius.circular(30),
      border: Border.all(
        color: active ? teal.withValues(alpha: .25) : Colors.transparent,
      ),
    ),
    child: label(
      text,
      size: 12,
      color: active ? teal : muted,
      weight: FontWeight.w700,
    ),
  );
  Widget rowItem(
    IconData icon,
    String title,
    String subtitle, {
    String? end,
    VoidCallback? tap,
  }) => Material(
    color: Colors.transparent,
    child: ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: teal),
      title: label(title, weight: FontWeight.w700),
      subtitle: label(subtitle, size: 12, color: muted),
      trailing: end == null
          ? const Icon(Icons.chevron_right)
          : label(end, size: 12, color: teal),
      onTap: tap,
    ),
  );
  Widget metric(String number, String caption) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        label(number, size: 23, weight: FontWeight.w800),
        const SizedBox(height: 4),
        label(caption, size: 11, color: muted),
      ],
    ),
  );
  Widget bar(double v) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          height: 18 + v * 70,
          decoration: BoxDecoration(
            color: teal.withValues(alpha: .25 + .7 * v),
            borderRadius: BorderRadius.circular(5),
          ),
        ),
      ),
    ),
  );
  Widget heatmap() => Wrap(
    spacing: 5,
    runSpacing: 5,
    children: List.generate(
      70,
      (i) => Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: (i % 7 == 0 || i % 5 == 0)
              ? teal
              : teal.withValues(alpha: (i % 3 + 1) * .13),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    ),
  );
  Widget calendar({bool month = true}) => panel(
    Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Icon(Icons.chevron_left),
            label(
              month ? 'November 2026' : 'This week',
              weight: FontWeight.w700,
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            'S',
            'M',
            'T',
            'W',
            'T',
            'F',
            'S',
          ].map((e) => label(e, size: 11, color: muted)).toList(),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: month ? 35 : 7,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            childAspectRatio: 1.12,
          ),
          itemBuilder: (c, i) {
            final n = month ? i + 1 : i + 22;
            final selected = n == 28;
            return Center(
              child: Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? teal
                      : (n % 4 == 0
                            ? teal.withValues(alpha: .13)
                            : Colors.transparent),
                  shape: BoxShape.circle,
                ),
                child: label(
                  '${month ? (n <= 30 ? n : '') : n}',
                  size: 12,
                  color: selected
                      ? Theme.of(context).colorScheme.onPrimary
                      : ink,
                ),
              ),
            );
          },
        ),
      ],
    ),
  );
  Widget titleBlock(String eyebrow, String title, String sub) {
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        label(
          eyebrow.toUpperCase(),
          size: 11,
          color: teal,
          weight: FontWeight.w800,
        ),
        const SizedBox(height: 7),
        label(
          title,
          size: widget.concept == 'c' ? 23 : 27,
          weight: FontWeight.w800,
        ),
        const SizedBox(height: 6),
        label(sub, size: 13, color: muted),
      ],
    );
    if (widget.concept == 'b') {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: widget.dark
              ? const Color(0xff16324f)
              : const Color(0xffe9eeff),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            Expanded(child: body),
            const SizedBox(width: 10),
            Icon(
              Icons.eco_outlined,
              color: widget.dark
                  ? const Color(0xff45a3f0)
                  : const Color(0xff2e5bff),
              size: 32,
            ),
          ],
        ),
      );
    }
    return body;
  }

  List<Widget> home() => [
    titleBlock(
      'Saturday · November 28',
      'A little better, every day',
      'Your habits are ready when you are.',
    ),
    const SizedBox(height: 20),
    panel(
      Row(
        children: [
          SizedBox(
            width: 66,
            height: 66,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 58,
                  height: 58,
                  child: CircularProgressIndicator(
                    value: 0.6,
                    strokeWidth: 6,
                    backgroundColor: teal.withValues(alpha: .15),
                    color: teal,
                  ),
                ),
                label('3/5', size: 13, weight: FontWeight.w800),
              ],
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                label('A good start', size: 17, weight: FontWeight.w800),
                const SizedBox(height: 4),
                label('3 of 5 habits completed today', size: 12, color: muted),
              ],
            ),
          ),
          const Icon(Icons.auto_awesome_outlined, size: 21),
        ],
      ),
      color: widget.concept == 'b' ? teal.withValues(alpha: .12) : null,
    ),
    section('Today’s habits', trailing: '5 planned'),
    habit(
      'Morning walk',
      '20 min · Morning',
      Icons.directions_walk,
      done: true,
    ),
    habit(
      'Read a few pages',
      '10 pages · Afternoon',
      Icons.menu_book_rounded,
      done: completed,
    ),
    habit('Drink water', '4 of 8 glasses · Anytime', Icons.water_drop_outlined),
    const SizedBox(height: 10),
    button('Create a habit', () => widget.onScreen('create')),
    if (widget.concept != 'c') ...[
      section('Your rhythm', trailing: 'View progress'),
      panel(
        Row(
          children: [
            metric('7 days', 'Current streak'),
            metric('82%', 'This week'),
            metric('12', 'Day best'),
          ],
        ),
      ),
    ],
  ];
  List<Widget> create() => [
    titleBlock(
      'Make it yours',
      'Create a habit',
      'Start small. You can adjust this later.',
    ),
    section('Habit name'),
    panel(label('e.g. Read before bed', color: muted)),
    section('What would you like to track?'),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        chip('Yes / No', active: true),
        chip('Count'),
        chip('Duration'),
        chip('Avoid'),
      ],
    ),
    section('Schedule'),
    panel(
      Column(
        children: [
          rowItem(
            Icons.repeat_rounded,
            'Every day',
            'Repeat on all days',
            end: 'Edit',
          ),
          const Divider(),
          rowItem(
            Icons.notifications_none,
            'Reminder',
            'Optional · 8:00 AM',
            end: 'Set',
          ),
        ],
      ),
    ),
    section('Appearance'),
    Row(
      children: [
        for (final c in [
          teal,
          const Color(0xff2e5bff),
          const Color(0xffffb020),
          const Color(0xffb76e73),
        ])
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: CircleAvatar(radius: 14, backgroundColor: c),
          ),
      ],
    ),
    const SizedBox(height: 22),
    button('Save habit', () => widget.onScreen('home'), icon: Icons.check),
  ];
  List<Widget> templates() => [
    titleBlock(
      'Find your next step',
      'Choose a template',
      'A starting point you can make your own.',
    ),
    section('Explore'),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        chip('All', active: true),
        chip('Wellbeing'),
        chip('Productivity'),
        chip('Lifestyle'),
      ],
    ),
    section('Popular habits'),
    habit('Drink water', 'Count · Anytime', Icons.water_drop_outlined),
    habit('Read a book', 'Count · Evening', Icons.menu_book_outlined),
    habit('Daily walk', 'Duration · Morning', Icons.directions_walk),
    habit('Plan tomorrow', 'Simple · Evening', Icons.edit_calendar_outlined),
  ];
  List<Widget> details() => [
    titleBlock(
      'Habit detail',
      'Morning walk',
      'A little movement, on your own terms.',
    ),
    const SizedBox(height: 20),
    panel(
      Row(
        children: [
          metric('7', 'Current streak'),
          metric('12', 'Best streak'),
          metric('18', 'Completions'),
        ],
      ),
    ),
    section('This week', trailing: '4 of 5 complete'),
    calendar(month: false),
    section('Schedule'),
    panel(
      Column(
        children: [
          rowItem(Icons.repeat, 'Monday to Friday', '20 minutes per day'),
          const Divider(),
          rowItem(Icons.notifications_none, 'Reminder', '8:00 AM'),
        ],
      ),
    ),
  ];
  List<Widget> checkin() => [
    titleBlock('Daily check-in', 'Morning walk', 'Saturday, November 28'),
    const SizedBox(height: 24),
    panel(
      Column(
        children: [
          Icon(Icons.directions_walk, color: teal, size: 40),
          const SizedBox(height: 14),
          label('How did it go?', size: 19, weight: FontWeight.w800),
          const SizedBox(height: 8),
          label('Your progress is yours to define.', color: muted, size: 13),
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              chip('10 min'),
              chip('20 min', active: true),
              chip('30 min'),
            ],
          ),
        ],
      ),
    ),
    const SizedBox(height: 18),
    button(
      'Mark as complete',
      () => widget.onScreen('home'),
      icon: Icons.check,
    ),
    const SizedBox(height: 10),
    Center(
      child: TextButton(
        onPressed: () => widget.onScreen('home'),
        child: const Text('Skip today'),
      ),
    ),
  ];
  List<Widget> progress({bool heat = false}) => [
    titleBlock(
      'Your progress',
      heat ? 'Activity heatmap' : 'Small steps add up',
      'An overview of your sample activity.',
    ),
    const SizedBox(height: 20),
    panel(
      Row(
        children: [
          metric('82%', 'Completion'),
          metric('7', 'Current streak'),
          metric('12', 'Best streak'),
        ],
      ),
    ),
    section(
      heat ? 'Last 10 weeks' : 'Weekly consistency',
      trailing: 'Last 7 days',
    ),
    panel(
      heat
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heatmap(),
                const SizedBox(height: 12),
                label(
                  'Less activity                         More activity',
                  size: 11,
                  color: muted,
                ),
              ],
            )
          : SizedBox(
              height: 105,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  bar(.3),
                  bar(.7),
                  bar(.5),
                  bar(.8),
                  bar(.6),
                  bar(.9),
                  bar(.4),
                ],
              ),
            ),
    ),
    section('Habit insights'),
    habit(
      'Morning walk',
      'Completed 18 times',
      Icons.directions_walk,
      done: true,
    ),
    habit(
      'Read a few pages',
      'Completed 12 times',
      Icons.menu_book,
      done: true,
    ),
  ];
  List<Widget> reminders() => [
    titleBlock(
      'Reminder settings',
      'A gentle nudge',
      'Reminders are optional and can be changed.',
    ),
    section('Morning walk'),
    panel(
      Column(
        children: [
          rowItem(
            Icons.notifications_active_outlined,
            'Daily reminder',
            'Monday to Friday',
            end: '8:00 AM',
          ),
          const Divider(),
          rowItem(Icons.schedule, 'Repeat', 'Scheduled days', end: 'Edit'),
        ],
      ),
    ),
    section('More options'),
    panel(
      Column(
        children: [
          rowItem(Icons.summarize_outlined, 'Daily summary', 'Off'),
          const Divider(),
          rowItem(Icons.volume_off_outlined, 'Quiet hours', '10 PM – 7 AM'),
        ],
      ),
    ),
  ];
  List<Widget> premium() => [
    titleBlock(
      'A little more room',
      'Habit Tracker Pro',
      'Build better habits without limits.',
    ),
    const SizedBox(height: 20),
    panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.auto_awesome, color: teal, size: 30),
          const SizedBox(height: 12),
          label('A calmer way to grow', size: 21, weight: FontWeight.w800),
          const SizedBox(height: 7),
          label(
            'One purchase. More ways to make it yours.',
            size: 13,
            color: muted,
          ),
          const SizedBox(height: 16),
          for (final t in [
            'Unlimited habits',
            'Advanced progress insights',
            'More templates and widgets',
            'Remove all ads',
            'Export and backup',
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: teal, size: 19),
                  const SizedBox(width: 10),
                  Expanded(child: label(t)),
                ],
              ),
            ),
        ],
      ),
    ),
    const SizedBox(height: 18),
    Center(
      child: label('Example price: \$4.99 · one-time', size: 13, color: muted),
    ),
    const SizedBox(height: 10),
    button('See purchase options', () {}, icon: Icons.lock_outline),
    Center(
      child: TextButton(
        onPressed: () {},
        child: const Text('Restore purchase'),
      ),
    ),
    Center(
      child: label('Preview only · no real purchase', size: 11, color: muted),
    ),
    const SizedBox(height: 8),
    Center(child: label('Privacy policy  ·  Terms', size: 12, color: teal)),
  ];
  List<Widget> settings() => [
    titleBlock('Preferences', 'Settings', 'Make your space feel like yours.'),
    section('Your experience'),
    panel(
      Column(
        children: [
          rowItem(
            Icons.contrast,
            'Appearance',
            widget.dark ? 'Dark' : 'Light',
            tap: widget.onTheme,
          ),
          const Divider(),
          rowItem(Icons.calendar_month_outlined, 'Week starts on', 'Monday'),
          const Divider(),
          rowItem(
            Icons.notifications_none,
            'Reminders',
            'Manage notifications',
            tap: () => widget.onScreen('reminders'),
          ),
        ],
      ),
    ),
    section('More'),
    panel(
      Column(
        children: [
          rowItem(
            Icons.workspace_premium_outlined,
            'Habit Tracker Pro',
            'Explore premium',
            tap: () => widget.onScreen('premium'),
          ),
          const Divider(),
          rowItem(
            Icons.lock_outline,
            'Privacy',
            'Your habits stay on your device',
          ),
        ],
      ),
    ),
  ];
  List<Widget> widgetPreview() => [
    titleBlock(
      'Home screen',
      'Your habits, at a glance',
      'A preview of a home screen widget.',
    ),
    const SizedBox(height: 24),
    panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.spa_outlined, color: teal),
              const SizedBox(width: 8),
              label('TODAY', size: 12, color: teal, weight: FontWeight.w800),
              const Spacer(),
              label('3 / 5', size: 12, color: muted),
            ],
          ),
          const SizedBox(height: 16),
          for (final x in ['Morning walk', 'Read a few pages', 'Drink water'])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.circle_outlined, color: teal, size: 21),
                  const SizedBox(width: 10),
                  Expanded(child: label(x)),
                ],
              ),
            ),
        ],
      ),
    ),
    const SizedBox(height: 18),
    label('Widget preview only', size: 12, color: muted),
  ];
  List<Widget> content() => switch (widget.screen) {
    'home' => home(),
    'create' => create(),
    'templates' => templates(),
    'details' => details(),
    'checkin' => checkin(),
    'weekly' => [
      titleBlock('Calendar', 'Your week', 'Every day is a fresh start.'),
      const SizedBox(height: 18),
      calendar(month: false),
      section('Saturday, November 28'),
      habit('Morning walk', '20 minutes', Icons.directions_walk, done: true),
      habit('Read a few pages', '10 pages', Icons.menu_book),
    ],
    'monthly' => [
      titleBlock('Calendar', 'Your month', 'See your rhythm over time.'),
      const SizedBox(height: 18),
      calendar(),
      section('November 28'),
      habit('Morning walk', 'Completed', Icons.directions_walk, done: true),
    ],
    'progress' => progress(),
    'heatmap' => progress(heat: true),
    'reminders' => reminders(),
    'widget' => widgetPreview(),
    'premium' => premium(),
    'settings' => settings(),
    'empty' => [
      titleBlock(
        'Today',
        'Start with one habit',
        'Small steps make room for meaningful change.',
      ),
      const SizedBox(height: 45),
      Center(child: Icon(Icons.spa_outlined, size: 72, color: teal)),
      const SizedBox(height: 22),
      Center(
        child: label(
          'Your habits will appear here',
          size: 17,
          weight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 10),
      Center(
        child: label(
          'Choose a template or create your own.',
          size: 13,
          color: muted,
        ),
      ),
      const SizedBox(height: 26),
      button('Create your first habit', () => widget.onScreen('create')),
    ],
    'error' => [
      titleBlock(
        'Something went wrong',
        'Couldn’t load habits',
        'Your saved habits have not been changed.',
      ),
      const SizedBox(height: 40),
      Center(child: Icon(Icons.cloud_off_outlined, size: 66, color: teal)),
      const SizedBox(height: 24),
      panel(
        label(
          'Please try again. If the problem continues, open Settings for support.',
          color: muted,
        ),
      ),
      const SizedBox(height: 20),
      button('Try again', () => widget.onScreen('home'), icon: Icons.refresh),
    ],
    _ => home(),
  };
  @override
  Widget build(BuildContext context) {
    final root = [
      'home',
      'weekly',
      'monthly',
      'progress',
      'settings',
    ].contains(widget.screen);
    return Scaffold(
      appBar: AppBar(
        systemOverlayStyle: widget.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        backgroundColor: Theme.of(context).colorScheme.surface,
        leading: root
            ? null
            : IconButton(
                onPressed: () => widget.onScreen('home'),
                icon: const Icon(Icons.arrow_back),
              ),
        title: Row(
          children: [
            Icon(Icons.spa_outlined, color: teal, size: 22),
            const SizedBox(width: 7),
            label('HABIT TRACKER', size: 12, weight: FontWeight.w900),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Preview screens',
            onSelected: widget.onScreen,
            itemBuilder: (c) => [
              for (final s in [
                'home',
                'create',
                'templates',
                'details',
                'checkin',
                'weekly',
                'monthly',
                'progress',
                'heatmap',
                'reminders',
                'widget',
                'premium',
                'settings',
                'empty',
                'error',
              ])
                PopupMenuItem(value: s, child: Text(s)),
            ],
            icon: Icon(Icons.more_horiz, color: muted),
          ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              key: ValueKey(widget.screen),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: teal.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: label(
                    'DESIGN PREVIEW · FICTIONAL DATA',
                    size: 10,
                    color: teal,
                    weight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 20),
                ...content(),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: root
          ? NavigationBar(
              selectedIndex: widget.screen == 'settings'
                  ? 3
                  : widget.screen == 'progress'
                  ? 2
                  : (widget.screen == 'weekly' || widget.screen == 'monthly')
                  ? 1
                  : 0,
              onDestinationSelected: (i) {
                tab = i;
                widget.onScreen(['home', 'monthly', 'progress', 'settings'][i]);
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.today_outlined),
                  label: 'Today',
                ),
                NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  label: 'Calendar',
                ),
                NavigationDestination(
                  icon: Icon(Icons.insights_outlined),
                  label: 'Progress',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  label: 'Settings',
                ),
              ],
            )
          : null,
    );
  }
}
