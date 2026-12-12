import 'package:flutter/material.dart';

const bg = Color(0xFF141517);
const cardBg = Color(0xFF1F2124);
const violet = Color(0xFF5B5EE6);
const violetDeep = Color(0xFF2E2A8F);
const muted = Color(0xFF9CA3AB);

class Person {
  String name, dob, blood, gender, followUp;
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

// Sample data only. Real data comes from Supabase in the next phase.
final people = <Person>[
  Person('Ananya Menon', '1992-03-12', 'B+', 'Female', '26 Dec 2026 · Dr. S. Nair'),
  Person('Ravi Menon', '1964-07-02', 'O+', 'Male'),
  Person('Meera Menon', '2015-01-20', 'A+', 'Female'),
];

final events = <Event>[
  Event(people[0], '2026-12-12', 'Consultation', 'Cardiology follow-up', 'City Care Hospital', 'Dr. S. Nair', 'Blood pressure review. Medicines adjusted.', ['Consultation notes', 'Prescription', 'Bill', 'Lab report'], 1200),
  Event(people[0], '2026-11-28', 'Laboratory', 'Blood test', 'Sunrise Diagnostics', '', 'Fasting sugar and lipid profile.', ['Lab report', 'Bill'], 850),
  Event(people[0], '2026-10-09', 'Discharge', 'Hospital discharge', 'City Care Hospital', 'Dr. S. Nair', 'Discharged after 4 days.', ['Discharge summary', 'Final bill'], 42500),
  Event(people[0], '2026-10-05', 'Admission', 'Hospital admission', 'City Care Hospital', 'Dr. S. Nair', 'Admitted with chest discomfort.', ['Admission note'], 0),
  Event(people[1], '2026-11-02', 'Consultation', 'Diabetes review', 'Green Valley Clinic', 'Dr. R. Pillai', 'HbA1c review.', ['Prescription', 'Lab report', 'Bill'], 950),
  Event(people[2], '2026-09-20', 'Consultation', 'Paediatric visit', 'Little Steps Clinic', 'Dr. A. Das', 'Seasonal fever.', ['Prescription', 'Bill'], 500),
];

final meds = <Med>[
  Med(people[0], 'Amlodipine 5 mg', 1, 0, 1, 30, '2026-12-12', 'After food', false),
  Med(people[0], 'Pantoprazole 40 mg', 1, null, null, 14, '2026-12-12', 'Before food', false),
  Med(people[0], 'Aspirin 75 mg', 0, 0, 1, 90, '2026-10-09', 'After food', true),
  Med(people[0], 'Paracetamol 500 mg', 1, 1, 1, 5, '2026-08-14', 'After food', true),
  Med(people[1], 'Metformin 500 mg', 1, 0, 1, 60, '2026-11-02', 'After food', true),
];
