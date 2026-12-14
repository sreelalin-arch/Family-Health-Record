import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

const bg = Color(0xFF141517);
bool isDark = true;
Color get cardBg => isDark ? const Color(0xFF1F2124) : Colors.white;
Color get accent => isDark ? const Color(0xFF9A9DFF) : const Color(0xFF4346C4);
const violet = Color(0xFF5B5EE6);
const muted = Color(0xFF6F7780);

String newId() => DateTime.now().microsecondsSinceEpoch.toString();

class Person {
  String name, dob, blood, gender, followUp;
  String id = '';
  Person(this.name, this.dob, this.blood, this.gender, [this.followUp = '']);
  int get age => DateTime.now().difference(DateTime.parse(dob)).inDays ~/ 365;
  String get initials => name
      .trim()
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase())
      .take(2)
      .join();
}

class Event {
  final Person person;
  final String date, category, title, hospital, doctor, summary;
  final List<String> docs;
  final int amount;
  final List<String> files;
  Event(this.person, this.date, this.category, this.title, this.hospital,
      this.doctor, this.summary, this.docs, this.amount, {List<String>? files})
      : files = files ?? <String>[];
}

class Med {
  final Person person;
  final String name, food, start;
  final int? morning, afternoon, night;
  final int days;
  bool confirmed;
  Med(this.person, this.name, this.morning, this.afternoon, this.night,
      this.days, this.start, this.food, this.confirmed);
  DateTime get end => DateTime.parse(start).add(Duration(days: days));
}

String fmt(String d) {
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final t = DateTime.parse(d);
  return '${t.day.toString().padLeft(2, '0')} ${m[t.month - 1]} ${t.year}';
}

String fmtDate(DateTime t) => fmt(t.toIso8601String().substring(0, 10));
String dose(int? v) => v == null ? '?' : '$v';

final people = <Person>[];
final events = <Event>[];
final meds = <Med>[];

String exportJson() => jsonEncode({
      'people': [
        for (final p in people) {'id': p.id, 'name': p.name, 'dob': p.dob, 'blood': p.blood, 'gender': p.gender, 'followUp': p.followUp}
      ],
      'events': [
        for (final e in events)
          {'person': e.person.id, 'date': e.date, 'category': e.category, 'title': e.title, 'hospital': e.hospital, 'doctor': e.doctor, 'summary': e.summary, 'docs': e.docs, 'amount': e.amount, 'files': e.files}
      ],
      'meds': [
        for (final m in meds)
          {'person': m.person.id, 'name': m.name, 'food': m.food, 'start': m.start, 'morning': m.morning, 'afternoon': m.afternoon, 'night': m.night, 'days': m.days, 'confirmed': m.confirmed}
      ],
    });

bool applyJson(String raw) {
  try {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final ps = <Person>[];
    final es = <Event>[];
    final ms = <Med>[];
    for (final x in j['people'] as List) {
      final m = x as Map<String, dynamic>;
      ps.add(Person(m['name'] as String, m['dob'] as String, (m['blood'] ?? '') as String, (m['gender'] ?? '') as String, (m['followUp'] ?? '') as String)..id = m['id'] as String);
    }
    Person? find(String id) {
      for (final p in ps) {
        if (p.id == id) return p;
      }
      return null;
    }

    for (final x in (j['events'] ?? []) as List) {
      final m = x as Map<String, dynamic>;
      final p = find(m['person'] as String);
      if (p == null) continue;
      es.add(Event(p, m['date'] as String, m['category'] as String, m['title'] as String, (m['hospital'] ?? '') as String, (m['doctor'] ?? '') as String, (m['summary'] ?? '') as String, List<String>.from(m['docs'] as List), (m['amount'] ?? 0) as int, files: List<String>.from((m['files'] ?? []) as List)));
    }
    for (final x in (j['meds'] ?? []) as List) {
      final m = x as Map<String, dynamic>;
      final p = find(m['person'] as String);
      if (p == null) continue;
      ms.add(Med(p, m['name'] as String, m['morning'] as int?, m['afternoon'] as int?, m['night'] as int?, m['days'] as int, m['start'] as String, m['food'] as String, m['confirmed'] as bool));
    }
    people
      ..clear()
      ..addAll(ps);
    events
      ..clear()
      ..addAll(es);
    meds
      ..clear()
      ..addAll(ms);
    return true;
  } catch (e) {
    return false;
  }
}

Future<void> loadStore() async {
  final sp = await SharedPreferences.getInstance();
  final raw = sp.getString('data');
  if (raw != null) applyJson(raw);
}

Future<void> saveStore() async {
  final sp = await SharedPreferences.getInstance();
  await sp.setString('data', exportJson());
  await writeBackupFile();
}

// A copy of your data lives in the FamilyHealth folder of the phone's storage,
// so it is still there if the app is deleted.
const backupDir = '/storage/emulated/0/FamilyHealth';
const backupFile = '$backupDir/family-health-backup.json';

Future<bool> storagePermission({bool ask = false}) async {
  try {
    var s = await Permission.manageExternalStorage.status;
    if (!s.isGranted && ask) s = await Permission.manageExternalStorage.request();
    return s.isGranted;
  } catch (e) {
    return false;
  }
}

Future<bool> writeBackupFile({bool ask = false}) async {
  try {
    if (people.isEmpty) return false; // never replace a saved backup with empty data
    if (!await storagePermission(ask: ask)) return false;
    final d = Directory(backupDir);
    if (!await d.exists()) await d.create(recursive: true);
    await File(backupFile).writeAsString(exportJson());
    return true;
  } catch (e) {
    return false;
  }
}

Future<bool> backupFileExists() async {
  try {
    return await File(backupFile).exists();
  } catch (e) {
    return false;
  }
}

// Returns ok, denied, none or bad.
Future<String> restoreFromFile() async {
  if (!await storagePermission(ask: true)) return 'denied';
  try {
    final f = File(backupFile);
    if (!await f.exists()) return 'none';
    if (!applyJson(await f.readAsString())) return 'bad';
    final sp = await SharedPreferences.getInstance();
    await sp.setString('data', exportJson());
    return 'ok';
  } catch (e) {
    return 'none';
  }
}

// Attached files (PDF, photo, Word). A copy is kept inside the app and, when
// allowed, in the FamilyHealth/files folder so it survives deleting the app.
Future<String> docsDir() async {
  final d = Directory('${(await getApplicationDocumentsDirectory()).path}/docs');
  if (!await d.exists()) await d.create(recursive: true);
  return d.path;
}

Future<String?> saveAttachment(String srcPath, String name) async {
  try {
    final safe = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final stored = '${DateTime.now().microsecondsSinceEpoch}_$safe';
    await File(srcPath).copy('${await docsDir()}/$stored');
    if (await storagePermission()) {
      final d = Directory('$backupDir/files');
      if (!await d.exists()) await d.create(recursive: true);
      await File(srcPath).copy('${d.path}/$stored');
    }
    return stored;
  } catch (e) {
    return null;
  }
}

Future<String?> findAttachment(String stored) async {
  try {
    final a = '${await docsDir()}/$stored';
    if (await File(a).exists()) return a;
    final b = '$backupDir/files/$stored';
    if (await File(b).exists()) return b;
  } catch (e) {
    return null;
  }
  return null;
}

String shownName(String stored) {
  final i = stored.indexOf('_');
  return i < 0 ? stored : stored.substring(i + 1);
}
