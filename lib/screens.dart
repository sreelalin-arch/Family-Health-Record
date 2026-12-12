import 'dart:async';
import 'dart:ui';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';
import 'data.dart';

void push(BuildContext c, Widget w) =>
    Navigator.push(c, MaterialPageRoute(builder: (_) => w));
void say(BuildContext c, String t) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(t)));
const white = TextStyle(color: Colors.white);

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

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginState();
}

class _LoginState extends State<LoginScreen> {
  StreamSubscription<AuthState>? sub;
  @override
  void initState() {
    super.initState();
    sub = sb.auth.onAuthStateChange.listen((d) {
      if (d.session != null && mounted) {
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const HomeScreen()), (r) => false);
      }
    });
  }

  @override
  void dispose() {
    sub?.cancel();
    super.dispose();
  }

  Future<void> _signIn() async {
    try {
      await sb.auth.signInWithOAuth(OAuthProvider.google, redirectTo: 'io.familyhealth.app://login-callback');
    } catch (e) {
      if (mounted) say(context, 'Sign-in failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const CircleAvatar(radius: 44, backgroundColor: violet, child: Icon(Icons.add, size: 44, color: Colors.white)),
          const SizedBox(height: 24),
          const Text('Family Health Records', textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          const Text('Keep every prescription, report and bill for your family in one private place.', textAlign: TextAlign.center, style: TextStyle(color: muted)),
          const SizedBox(height: 28),
          OutlinedButton(
            onPressed: _signIn,
            child: const Padding(padding: EdgeInsets.all(10), child: Text('Continue with Google')),
          ),
        ]),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeState();
}

class _HomeState extends State<HomeScreen> {
  final pc = PageController(viewportFraction: 0.82);
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await sb.from('individuals').select().order('created_at');
      people
        ..clear()
        ..addAll(rows.map<Person>((r) => Person(r['full_name'] as String, r['date_of_birth'] as String, (r['blood_group'] ?? '') as String, (r['gender'] ?? '') as String)..id = r['id'] as String));
    } catch (e) {
      if (mounted) say(context, 'Could not load your people: $e');
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _add() async {
    final n = TextEditingController(), d = TextEditingController(), b = TextEditingController(text: 'O+');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add individual'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: n, decoration: const InputDecoration(labelText: 'Full name')),
          TextField(controller: d, decoration: const InputDecoration(labelText: 'Date of birth (YYYY-MM-DD)')),
          TextField(controller: b, decoration: const InputDecoration(labelText: 'Blood group')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (!mounted) return;
    if (ok == true && n.text.trim().isNotEmpty && DateTime.tryParse(d.text.trim()) != null) {
      try {
        await sb.from('individuals').insert({'full_name': n.text.trim(), 'date_of_birth': d.text.trim(), 'blood_group': b.text.trim()});
        await _load();
      } catch (e) {
        if (mounted) say(context, 'Could not save: $e');
      }
    } else if (ok == true) {
      say(context, 'Enter a name and a date like 1990-05-21');
    }
  }

  Future<void> _delete(Person p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this profile?'),
        content: Text('All records for ${p.name} will be removed. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Yes, delete')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await sb.from('individuals').delete().eq('id', p.id);
        await _load();
      } catch (e) {
        if (mounted) say(context, 'Could not delete: $e');
      }
    }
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
    final docs = mine.fold<int>(0, (a, e) => a + e.docs.length);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 36),
      child: GestureDetector(
        onTap: () => push(context, DashboardScreen(p)),
        onLongPress: () => _delete(p),
        child: glass(Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(radius: 44, backgroundColor: const Color(0x33FFFFFF), child: Text(p.initials, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white))),
            const SizedBox(height: 18),
            Text(p.name, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: Colors.white)),
            Text('Age ${p.age} · Born ${fmt(p.dob)}', style: const TextStyle(color: Color(0xE6FFFFFF))),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              Chip(label: Text('Blood ${p.blood}')),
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
    return Scaffold(
      appBar: AppBar(title: const Text('Family records'), actions: [
        IconButton(icon: const Icon(Icons.account_circle_outlined), onPressed: () => push(context, const AccountScreen())),
      ]),
      body: loading ? const Center(child: CircularProgressIndicator()) : Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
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
                  child: const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.add, size: 48, color: violet),
                    Text('Add individual', style: TextStyle(color: violet, fontWeight: FontWeight.w600)),
                  ])),
                ),
              ),
            );
          }
          return _card(people[i]);
        },
      ),
              ),
            ),
    );
  }
}

class DashboardScreen extends StatelessWidget {
  final Person p;
  const DashboardScreen(this.p, {super.key});

  Widget _tile(BuildContext c, IconData i, String t, Widget next) => InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => push(c, next),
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
    final ev = events.where((e) => e.person == p).toList();
    final docs = ev.fold<int>(0, (a, e) => a + e.docs.length);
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
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.4,
          children: [
            _tile(context, Icons.timeline, 'Medical timeline', TimelineScreen(p)),
            _tile(context, Icons.medication_outlined, 'Medicines', MedicinesScreen(p)),
            _tile(context, Icons.description_outlined, 'Documents', DocumentsScreen(p)),
            _tile(context, Icons.medical_services_outlined, 'Consultations', TimelineScreen(p, category: 'Consultation', title: 'Consultations')),
            _tile(context, Icons.local_hospital_outlined, 'Admissions', TimelineScreen(p, category: 'Admission', title: 'Admissions')),
            _tile(context, Icons.assignment_outlined, 'Discharge summaries', TimelineScreen(p, category: 'Discharge', title: 'Discharge summaries')),
            _tile(context, Icons.currency_rupee, 'Bills & expenses', BillsScreen(p)),
            _tile(context, Icons.science_outlined, 'Laboratory reports', TimelineScreen(p, category: 'Laboratory', title: 'Laboratory reports')),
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
      body: ListView(padding: const EdgeInsets.all(16), children: [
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
          const Padding(padding: EdgeInsets.all(24), child: Text('Nothing here yet. Upload a PDF to add records.', style: TextStyle(color: muted))),
        for (final e in list)
          InkWell(
            onTap: () => push(context, EventScreen(e)),
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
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

class EventScreen extends StatelessWidget {
  final Event e;
  const EventScreen(this.e, {super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(fmt(e.date))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(e.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        Text(e.doctor.isEmpty ? e.hospital : '${e.hospital} · ${e.doctor}', style: const TextStyle(color: muted)),
        const SizedBox(height: 8),
        Text(e.summary),
        const SizedBox(height: 16),
        Text('Documents (${e.docs.length})', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        for (final d in e.docs) docRow(context, d, ''),
      ]),
    );
  }
}

Widget docRow(BuildContext c, String name, String sub) => Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        Icon(Icons.picture_as_pdf_outlined, color: accent),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
          if (sub.isNotEmpty) Text(sub, style: const TextStyle(color: muted, fontSize: 12)),
        ])),
        TextButton(onPressed: () => say(c, 'The PDF viewer arrives in the next phase'), child: const Text('View')),
        TextButton(onPressed: () => say(c, 'Download arrives in the next phase'), child: const Text('Download')),
      ]),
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
        for (final e in ev)
          for (final d in e.docs) docRow(context, d, '${e.title} · ${fmt(e.date)}'),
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
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(m.name, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text('${m.food} · ${m.days} days · until ${fmtDate(m.end)}', style: const TextStyle(color: muted, fontSize: 12)),
          ])),
          Text('${dose(m.morning)} - ${dose(m.afternoon)} - ${dose(m.night)}', style: const TextStyle(fontWeight: FontWeight.w700)),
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
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (pending.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE8A317))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Check this prescription', style: TextStyle(fontWeight: FontWeight.w700)),
              const Text('Read from the PDF by AI. A ? means the dose was not stated. Confirm before it becomes active.', style: TextStyle(color: muted, fontSize: 13)),
              const SizedBox(height: 10),
              for (final m in pending) _row(m),
              FilledButton(
                onPressed: () => setState(() {
                  for (final m in pending) {
                    m.confirmed = true;
                  }
                }),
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
        for (final e in b) docRow(context, '₹${e.amount} · ${e.hospital}', fmt(e.date)),
      ]),
    );
  }
}

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ListTile(leading: const CircleAvatar(child: Icon(Icons.person)), title: Text(sb.auth.currentUser?.email ?? 'Signed in')),
        const SizedBox(height: 8),
        FilledButton(onPressed: () => say(context, 'Your people are already saved in your account'), child: const Text('Back up now')),
        const SizedBox(height: 10),
        OutlinedButton(onPressed: () => say(context, 'Restore arrives in the next phase'), child: const Text('Restore from backup')),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () async {
            await sb.auth.signOut();
            if (!context.mounted) return;
            Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (r) => false);
          },
          child: const Text('Sign out'),
        ),
        const Padding(padding: EdgeInsets.only(top: 20), child: Text('This app keeps records and is not medical advice.', style: TextStyle(color: muted, fontSize: 12))),
      ]),
    );
  }
}
