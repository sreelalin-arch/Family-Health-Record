import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

SupabaseClient get sb => Supabase.instance.client;

const bg = Color(0xFF141517);
bool isDark = true;
Color get cardBg => isDark ? const Color(0xFF1F2124) : Colors.white;
Color get accent => isDark ? const Color(0xFF9A9DFF) : const Color(0xFF4346C4);
const violet = Color(0xFF5B5EE6);
const violetDeep = Color(0xFF2E2A8F);
const muted = Color(0xFF6F7780);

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
  Event(this.person, this.date, this.category, this.title, this.hospital,
      this.doctor, this.summary, this.docs, this.amount);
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

// People now come from your Supabase account. Events and medicines are added in later phases.
final people = <Person>[];
final events = <Event>[];
final meds = <Med>[];
