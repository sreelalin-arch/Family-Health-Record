import 'dart:ui';
import 'package:file_picker/file_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data.dart';

void push(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));
void say(BuildContext c, String t) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(t)));

Widget glass(Widget child) => Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [BoxShadow(color: Color(0x885B5EE6), blurRadius: 30, offset: Offset(0, 16), spreadRadius: -14)],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0x3DFFFFFF)),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: isDark ? const [Color(0xFF6366F1), Color(0x552E2A8F)] : const [Color(0xFF6366F1), Color(0xFF3B3AA8)],
              ),
            ),
            child: child,
          ),
        ),
      ),
    );

Future<String?> pickDate(BuildContext c, String? initial) async {
  final d = await showDatePicker(
    context: c,
    initialDate: DateTime.tryParse(initial ?? '') ?? DateTime.now(),
    firstDate: DateTime(1920),
    lastDate: DateTime(2100),
  );
  if (d == null) return null;
  return d.toIso8601String().substring(0, 10);
}

Future<bool> confirmDelete(BuildContext c, String what) async {
  final ok = await showDialog<bool>(
    context: c,
    builder: (ctx) => AlertDialog(
      title: Text('Delete $what?'),
      content: const Text('This cannot be undone.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Yes, delete')),
      ],
    ),
  );
  return ok == true;
}

Future<List<String>> pickAttachments() async {
  final r = await FilePicker.platform.pickFiles(
    allowMultiple: true,
    type: FileType.custom,
    allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx'],
  );
  if (r == null) return [];
  final out = <String>[];
  for (final f in r.files) {
    final p = f.path;
    if (p == null) continue;
    final s = await saveAttachment(p, f.name);
    if (s != null) out.add(s);
  }
  return out;
}

Future<void> openAttachment(BuildContext context, String stored) async {
  final path = await findAttachment(stored);
  if (!context.mounted) return;
  if (path == null) {
    say(context, 'File not found on this phone');
    return;
  }
  final r = await OpenFilex.open(path);
  if (r.type != ResultType.done && context.mounted) {
    say(context, 'Could not open the file. Install a viewer app for this file type.');
  }
}

IconData iconFor(String name) {
  final n = name.toLowerCase();
  if (n.endsWith('.pdf')) return Icons.picture_as_pdf_outlined;
  if (n.endsWith('.jpg') || n.endsWith('.jpeg') || n.endsWith('.png')) return Icons.image_outlined;
  return Icons.description_outlined;
}

Future<void> personForm(BuildContext context, Person? p) async {
  final n = TextEditingController(text: p?.name ?? '');
  final b = TextEditingController(text: p?.blood ?? '');
  final f = TextEditingController(text: p?.followUp ?? '');
  String dob = p?.dob ?? '';
  String gender = p?.gender ?? '';
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: Text(p == null ? 'Add individual' : 'Edit individual'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(controller: n, decoration: const InputDecoration(labelText: 'Full name')),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () async {
                final d = await pickDate(ctx, dob.isEmpty ? '1990-01-01' : dob);
                if (d != null) set(() => dob = d);
              },
              child: Text(dob.isEmpty ? 'Pick date of birth' : 'Born ${fmt(dob)}'),
            ),
            TextField(controller: b, decoration: const InputDecoration(labelText: 'Blood group (for example B+)')),
            const SizedBox(height: 8),
            Wrap(spacing: 6, children: [
              for (final g in ['Female', 'Male', 'Other'])
                ChoiceChip(label: Text(g), selected: gender == g, onSelected: (_) => set(() => gender = gender == g ? '' : g)),
            ]),
            TextField(controller: f, decoration: const InputDecoration(labelText: 'Next follow-up (optional)')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    ),
  );
  if (ok != true) return;
  if (n.text.trim().isEmpty || dob.isEmpty) {
    if (context.mounted) say(context, 'Enter a name and pick a date of birth');
    return;
  }
  if (p == null) {
    people.add(Person(n.text.trim(), dob, b.text.trim(), gender, f.text.trim())..id = newId());
  } else {
    p.name = n.text.trim();
    p.dob = dob;
    p.blood = b.text.trim();
    p.gender = gender;
    p.followUp = f.text.trim();
  }
  await saveStore();
}

Future<void> eventForm(BuildContext context, Person p, [String? category]) async {
  String cat = category ?? 'Consultation';
  String date = DateTime.now().toIso8601String().substring(0, 10);
  final title = TextEditingController();
  final hosp = TextEditingController();
  final doc = TextEditingController();
  final sum = TextEditingController();
  final amt = TextEditingController();
  final docs = TextEditingController();
  final attached = <String>[];
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: const Text('Add medical record'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 6, children: [
              for (final c in ['Consultation', 'Laboratory', 'Admission', 'Discharge'])
                ChoiceChip(label: Text(c), selected: cat == c, onSelected: (_) => set(() => cat = c)),
            ]),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () async {
                final d = await pickDate(ctx, date);
                if (d != null) set(() => date = d);
              },
              child: Text('Date: ${fmt(date)}'),
            ),
            TextField(controller: title, decoration: const InputDecoration(labelText: 'Title (for example Cardiology follow-up)')),
            TextField(controller: hosp, decoration: const InputDecoration(labelText: 'Hospital or clinic')),
            TextField(controller: doc, decoration: const InputDecoration(labelText: 'Doctor')),
            TextField(controller: sum, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes (diagnosis, advice)')),
            TextField(controller: amt, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Bill amount in rupees (optional)')),
            TextField(controller: docs, decoration: const InputDecoration(labelText: 'Document names (optional, separated by commas)')),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final n = await pickAttachments();
                if (n.isNotEmpty) set(() => attached.addAll(n));
              },
              icon: const Icon(Icons.attach_file),
              label: Text(attached.isEmpty ? 'Attach PDF, photo or Word file' : '${attached.length} file(s) attached'),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    ),
  );
  if (ok != true) return;
  if (title.text.trim().isEmpty) {
    if (context.mounted) say(context, 'Enter a title');
    return;
  }
  final names = docs.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  events.add(Event(p, date, cat, title.text.trim(), hosp.text.trim(), doc.text.trim(), sum.text.trim(), names, int.tryParse(amt.text.trim()) ?? 0, files: attached));
  await saveStore();
}

Future<void> medForm(BuildContext context, Person p) async {
  String start = DateTime.now().toIso8601String().substring(0, 10);
  String food = 'After food';
  final name = TextEditingController();
  final m = TextEditingController();
  final a = TextEditingController();
  final n = TextEditingController();
  final days = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: const Text('Add medicine'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Medicine and strength')),
            Row(children: [
              Expanded(child: TextField(controller: m, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Morning'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: a, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Afternoon'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: n, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Night'))),
            ]),
            const Text('Leave a dose empty if it was not stated.', style: TextStyle(color: muted, fontSize: 12)),
            TextField(controller: days, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Number of days')),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () async {
                final d = await pickDate(ctx, start);
                if (d != null) set(() => start = d);
              },
              child: Text('Start date: ${fmt(start)}'),
            ),
            Wrap(spacing: 6, children: [
              for (final f in ['After food', 'Before food', 'Any time'])
                ChoiceChip(label: Text(f), selected: food == f, onSelected: (_) => set(() => food = f)),
            ]),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    ),
  );
  if (ok != true) return;
  final d = int.tryParse(days.text.trim());
  if (name.text.trim().isEmpty || d == null || d < 1) {
    if (context.mounted) say(context, 'Enter the medicine name and number of days');
    return;
  }
  meds.add(Med(p, name.text.trim(), int.tryParse(m.text.trim()), int.tryParse(a.text.trim()), int.tryParse(n.text.trim()), d, start, food, true));
  await saveStore();
}

Future<void> restoreFromPhone(BuildContext context) async {
  final r = await restoreFromFile();
  if (!context.mounted) return;
  say(
    context,
    r == 'ok'
        ? 'Data restored from phone storage'
        : r == 'denied'
            ? 'Allow "All files access" for Family Health, then try again'
            : r == 'bad'
                ? 'The saved file could not be read'
                : 'No saved backup found on this phone',
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeState();
}

class _HomeState extends State<HomeScreen> {
  final pc = PageController(viewportFraction: 0.82);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _askStorage());
  }

  Future<void> _askStorage() async {
    if (await storagePermission()) {
      if (people.isEmpty && await backupFileExists() && mounted) {
        final yes = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Saved data found'),
            content: const Text('A backup from this phone was found. Restore it now?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not now')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Restore')),
            ],
          ),
        );
        if (yes == true && mounted) {
          await restoreFromPhone(context);
          if (mounted) setState(() {});
        }
      }
      return;
    }
    if (!mounted) return;
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keep your data safe'),
        content: const Text('To keep your records even if the app is deleted, Family Health saves a backup file in the FamilyHealth folder on your phone. Android will ask you to allow "All files access".'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Later')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Allow')),
        ],
      ),
    );
    if (go != true || !mounted) return;
    if (await storagePermission(ask: true) && await backupFileExists() && people.isEmpty) {
      if (mounted) await restoreFromPhone(context);
    } else {
      await writeBackupFile();
    }
    if (mounted) setState(() {});
  }

  Future<void> _add() async {
    await personForm(context, null);
    if (mounted) setState(() {});
  }

  void _menu(Person p) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Edit details'),
            onTap: () async {
              Navigator.pop(ctx);
              await personForm(context, p);
              if (mounted) setState(() {});
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Delete profile'),
            onTap: () async {
              Navigator.pop(ctx);
              if (await confirmDelete(context, p.name)) {
                events.removeWhere((e) => e.person == p);
                meds.removeWhere((m) => m.person == p);
                people.remove(p);
                await saveStore();
                if (mounted) setState(() {});
              }
            },
          ),
        ]),
      ),
    );
  }

  Widget _stat(String v, String l) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: const Color(0x1FFFFFFF), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0x30FFFFFF))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(v, style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white)),
            Text(l, style: const TextStyle(fontSize: 12, color: Color(0xCCFFFFFF))),
          ]),
        ),
      );

  Widget _card(Person p) {
    final mine = events.where((e) => e.person == p);
    final visits = mine.where((e) => e.category == 'Consultation').map((e) => e.date).toList()..sort();
    final docs = mine.fold<int>(0, (a, e) => a + e.docs.length + e.files.length);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 36),
      child: GestureDetector(
        onTap: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => DashboardScreen(p)));
          if (mounted) setState(() {});
        },
        onLongPress: () => _menu(p),
        child: glass(Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(radius: 44, backgroundColor: const Color(0x33FFFFFF), child: Text(p.initials, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white))),
            const SizedBox(height: 18),
            Text(p.name, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: Colors.white)),
            Text('Age ${p.age} · Born ${fmt(p.dob)}', style: const TextStyle(color: Color(0xE6FFFFFF))),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              if (p.blood.isNotEmpty) Chip(label: Text('Blood ${p.blood}')),
              if (p.gender.isNotEmpty) Chip(label: Text(p.gender)),
            ]),
            const Spacer(),
            Row(children: [
              _stat(visits.isEmpty ? 'None yet' : fmt(visits.last), 'Last consultation'),
              const SizedBox(width: 10),
              _stat('$docs', 'Documents'),
            ]),
          ]),
        )),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final exit = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Exit app?'),
            content: const Text('Do you want to close Family Health?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Stay')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Exit')),
            ],
          ),
        );
        if (exit == true) SystemNavigator.pop();
      },
      child: Scaffold(
      appBar: AppBar(title: const Text('Family records'), actions: [
        IconButton(
          tooltip: 'Backup',
          icon: const Icon(Icons.cloud_upload_outlined),
          onPressed: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => const BackupScreen()));
            if (mounted) setState(() {});
          },
        ),
      ]),
      body: Column(children: [
        SizedBox(
          height: MediaQuery.of(context).size.height * 0.5,
          child: PageView.builder(
            controller: pc,
            itemCount: people.length + 1,
            itemBuilder: (ctx, i) {
              if (i == people.length) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(8, 12, 8, 36),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(28),
                    onTap: _add,
                    child: Container(
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), border: Border.all(color: violet, width: 2)),
                      child: const Center(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.add, size: 48, color: violet),
                          Text('Add individual', style: TextStyle(color: violet, fontWeight: FontWeight.w600)),
                        ]),
                      ),
                    ),
                  ),
                );
              }
              return _card(people[i]);
            },
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Text('Swipe to switch person. Tap a card to open it. Press and hold to edit or delete.', textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 13)),
        ),
        if (people.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: OutlinedButton(
              onPressed: () async {
                await restoreFromPhone(context);
                if (mounted) setState(() {});
              },
              child: const Text('Restore saved data from phone storage'),
            ),
          ),
      ]),
    ));
  }
}

class DashboardScreen extends StatefulWidget {
  final Person p;
  const DashboardScreen(this.p, {super.key});
  @override
  State<DashboardScreen> createState() => _DashState();
}

class _DashState extends State<DashboardScreen> {
  Widget _tile(IconData i, String t, Widget next) => InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => next));
          if (mounted) setState(() {});
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Icon(i, color: accent, size: 28),
            Text(t, style: const TextStyle(fontWeight: FontWeight.w600)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final ev = events.where((e) => e.person == p).toList();
    final docs = ev.fold<int>(0, (a, e) => a + e.docs.length + e.files.length);
    final spent = ev.fold<int>(0, (a, e) => a + e.amount);
    return Scaffold(
      appBar: AppBar(title: Text(p.name)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        glass(Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Next follow-up', style: TextStyle(color: Color(0xCCFFFFFF))),
            Text(p.followUp.isEmpty ? 'Nothing scheduled' : p.followUp, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
            Text('$docs documents · ₹$spent spent', style: const TextStyle(color: Color(0xCCFFFFFF))),
          ]),
        )),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () async {
            await eventForm(context, p);
            if (mounted) setState(() {});
          },
          icon: const Icon(Icons.add),
          label: const Text('Add medical record'),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.4,
          children: [
            _tile(Icons.timeline, 'Medical timeline', TimelineScreen(p)),
            _tile(Icons.medication_outlined, 'Medicines', MedicinesScreen(p)),
            _tile(Icons.description_outlined, 'Documents', DocumentsScreen(p)),
            _tile(Icons.medical_services_outlined, 'Consultations', TimelineScreen(p, category: 'Consultation', title: 'Consultations')),
            _tile(Icons.local_hospital_outlined, 'Admissions', TimelineScreen(p, category: 'Admission', title: 'Admissions')),
            _tile(Icons.assignment_outlined, 'Discharge summaries', TimelineScreen(p, category: 'Discharge', title: 'Discharge summaries')),
            _tile(Icons.currency_rupee, 'Bills & expenses', BillsScreen(p)),
            _tile(Icons.science_outlined, 'Laboratory reports', TimelineScreen(p, category: 'Laboratory', title: 'Laboratory reports')),
          ],
        ),
      ]),
    );
  }
}

class TimelineScreen extends StatefulWidget {
  final Person p;
  final String? category;
  final String title;
  const TimelineScreen(this.p, {this.category, this.title = 'Timeline', super.key});
  @override
  State<TimelineScreen> createState() => _TlState();
}

class _TlState extends State<TimelineScreen> {
  String f = 'All';
  @override
  Widget build(BuildContext context) {
    final list = events
        .where((e) => e.person == widget.p && (widget.category != null ? e.category == widget.category : (f == 'All' || e.category == f)))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await eventForm(context, widget.p, widget.category);
          if (mounted) setState(() {});
        },
        child: const Icon(Icons.add),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 90), children: [
        if (widget.category == null)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final c in ['All', 'Consultation', 'Laboratory', 'Admission', 'Discharge'])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(label: Text(c), selected: f == c, onSelected: (_) => setState(() => f = c)),
                ),
            ]),
          ),
        if (list.isEmpty)
          const Padding(padding: EdgeInsets.all(24), child: Text('Nothing here yet. Tap + to add a record.', style: TextStyle(color: muted))),
        for (final e in list)
          InkWell(
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => EventScreen(e)));
              if (mounted) setState(() {});
            },
            child: Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(18), border: const Border(left: BorderSide(color: violet, width: 4))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${fmt(e.date)} · ${e.category}', style: const TextStyle(color: muted, fontSize: 13)),
                Text(e.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                Text(e.doctor.isEmpty ? e.hospital : '${e.hospital} · ${e.doctor}', style: const TextStyle(color: muted)),
              ]),
            ),
          ),
      ]),
    );
  }
}

class EventScreen extends StatefulWidget {
  final Event e;
  const EventScreen(this.e, {super.key});
  @override
  State<EventScreen> createState() => _EvState();
}

class _EvState extends State<EventScreen> {
  Event get e => widget.e;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(fmt(e.date)), actions: [
        IconButton(
          tooltip: 'Delete',
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            if (await confirmDelete(context, 'this record')) {
              events.remove(e);
              await saveStore();
              if (context.mounted) Navigator.pop(context);
            }
          },
        ),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(e.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        Text(e.doctor.isEmpty ? e.hospital : '${e.hospital} · ${e.doctor}', style: const TextStyle(color: muted)),
        const SizedBox(height: 8),
        if (e.summary.isNotEmpty) Text(e.summary),
        if (e.amount > 0) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Bill: ₹${e.amount}', style: const TextStyle(fontWeight: FontWeight.w600))),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () async {
            final n = await pickAttachments();
            if (n.isEmpty) return;
            e.files.addAll(n);
            await saveStore();
            if (mounted) setState(() {});
          },
          icon: const Icon(Icons.attach_file),
          label: const Text('Attach PDF, photo or Word file'),
        ),
        const SizedBox(height: 12),
        Text('Attached files (${e.files.length})', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        if (e.files.isEmpty) const Text('No files attached yet.', style: TextStyle(color: muted)),
        for (final f in e.files)
          docRow(
            context,
            shownName(f),
            '',
            icon: iconFor(f),
            onTap: () => openAttachment(context, f),
            onDelete: () async {
              if (await confirmDelete(context, 'this file')) {
                e.files.remove(f);
                await saveStore();
                if (mounted) setState(() {});
              }
            },
          ),
        if (e.docs.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text('Listed documents', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          for (final d in e.docs) docRow(context, d, ''),
        ],
      ]),
    );
  }
}

Widget docRow(BuildContext c, String name, String sub, {IconData icon = Icons.picture_as_pdf_outlined, VoidCallback? onTap, VoidCallback? onDelete}) => Container(
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Icon(icon, color: accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                if (sub.isNotEmpty) Text(sub, style: const TextStyle(color: muted, fontSize: 12)),
              ]),
            ),
            if (onTap != null) const Text('Open', style: TextStyle(color: muted)),
            if (onDelete != null) IconButton(icon: const Icon(Icons.close, size: 20), tooltip: 'Remove', onPressed: onDelete),
          ]),
        ),
      ),
    );

class DocumentsScreen extends StatelessWidget {
  final Person p;
  const DocumentsScreen(this.p, {super.key});
  @override
  Widget build(BuildContext context) {
    final ev = events.where((e) => e.person == p).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Documents')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (ev.every((e) => e.docs.isEmpty && e.files.isEmpty)) const Text('No documents yet. Open a record and attach a PDF, photo or Word file.', style: TextStyle(color: muted)),
        for (final e in ev) ...[
          for (final f in e.files) docRow(context, shownName(f), '${e.title} · ${fmt(e.date)}', icon: iconFor(f), onTap: () => openAttachment(context, f)),
          for (final d in e.docs) docRow(context, d, '${e.title} · ${fmt(e.date)}'),
        ],
      ]),
    );
  }
}

class MedicinesScreen extends StatefulWidget {
  final Person p;
  const MedicinesScreen(this.p, {super.key});
  @override
  State<MedicinesScreen> createState() => _MedState();
}

class _MedState extends State<MedicinesScreen> {
  Widget _row(Med m) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(m.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text('${m.food} · ${m.days} days · until ${fmtDate(m.end)}', style: const TextStyle(color: muted, fontSize: 12)),
            ]),
          ),
          Text('${dose(m.morning)} - ${dose(m.afternoon)} - ${dose(m.night)}', style: const TextStyle(fontWeight: FontWeight.w700)),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline, size: 20),
            onPressed: () async {
              if (await confirmDelete(context, m.name)) {
                meds.remove(m);
                await saveStore();
                if (mounted) setState(() {});
              }
            },
          ),
        ]),
      );

  Widget _section(String t, List<Med> l) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text(t, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
        if (l.isEmpty) const Text('None.', style: TextStyle(color: muted)),
        for (final m in l) _row(m),
      ]);

  @override
  Widget build(BuildContext context) {
    final mine = meds.where((m) => m.person == widget.p).toList();
    final pending = mine.where((m) => !m.confirmed).toList();
    final now = DateTime.now();
    final current = mine.where((m) => m.confirmed && m.end.isAfter(now)).toList();
    final done = mine.where((m) => m.confirmed && !m.end.isAfter(now)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Medicines')),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await medForm(context, widget.p);
          if (mounted) setState(() {});
        },
        child: const Icon(Icons.add),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 90), children: [
        if (pending.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE8A317))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Check these medicines', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final m in pending) _row(m),
              FilledButton(
                onPressed: () async {
                  for (final m in pending) {
                    m.confirmed = true;
                  }
                  await saveStore();
                  if (mounted) setState(() {});
                },
                child: const Text('Confirm and activate'),
              ),
            ]),
          ),
        _section('Current', current),
        _section('Completed', done),
      ]),
    );
  }
}

class BillsScreen extends StatelessWidget {
  final Person p;
  const BillsScreen(this.p, {super.key});
  @override
  Widget build(BuildContext context) {
    final b = events.where((e) => e.person == p && e.amount > 0).toList()..sort((a, c) => c.date.compareTo(a.date));
    final total = b.fold<int>(0, (a, e) => a + e.amount);
    return Scaffold(
      appBar: AppBar(title: const Text('Bills & expenses')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        glass(Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Total medical expenses', style: TextStyle(color: Color(0xCCFFFFFF))),
            Text('₹$total', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white)),
            Text('${b.length} bills', style: const TextStyle(color: Color(0xCCFFFFFF))),
          ]),
        )),
        for (final e in b) docRow(context, '₹${e.amount} · ${e.hospital.isEmpty ? e.title : e.hospital}', fmt(e.date)),
      ]),
    );
  }
}

class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key});

  Future<void> _restore(BuildContext context) async {
    final t = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore from backup'),
        content: TextField(controller: t, maxLines: 6, decoration: const InputDecoration(hintText: 'Paste your backup text here')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Restore')),
        ],
      ),
    );
    if (ok != true) return;
    if (applyJson(t.text.trim())) {
      await saveStore();
      if (context.mounted) say(context, 'Backup restored');
    } else {
      if (context.mounted) say(context, 'That does not look like a backup');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backup')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Your records are saved on this phone. A second copy is kept in the FamilyHealth folder of your phone storage, so it survives deleting the app. If you lose the phone, copy the backup text and keep it somewhere safe.'),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () async {
            final ok = await writeBackupFile(ask: true);
            if (context.mounted) say(context, ok ? 'Saved to the FamilyHealth folder' : 'Not saved. Add a person first and allow "All files access".');
          },
          child: const Text('Save to phone storage now'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () async {
            await restoreFromPhone(context);
          },
          child: const Text('Restore from phone storage'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: exportJson()));
            if (context.mounted) say(context, 'Backup copied. Paste it into a note or WhatsApp chat with yourself.');
          },
          child: const Text('Copy backup to clipboard'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(onPressed: () => _restore(context), child: const Text('Restore from backup')),
        const Padding(padding: EdgeInsets.only(top: 20), child: Text('This app keeps records and is not medical advice.', style: TextStyle(color: muted, fontSize: 12))),
      ]),
    );
  }
}
