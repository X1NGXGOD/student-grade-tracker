import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/semester.dart';
import '../models/course.dart';
import '../models/assignment.dart';
import '../models/attendance.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _db;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'grade_tracker.db');

    return openDatabase(
      path,
      version: 1,
      onOpen: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE semesters (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            start_date TEXT NOT NULL,
            end_date TEXT NOT NULL,
            is_current INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE courses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            semester_id INTEGER NOT NULL,
            name TEXT NOT NULL,
            code TEXT NOT NULL,
            credits INTEGER NOT NULL,
            instructor TEXT NOT NULL,
            color INTEGER NOT NULL,
            target_grade REAL,
            FOREIGN KEY (semester_id) REFERENCES semesters(id) ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE assignments (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            course_id INTEGER NOT NULL,
            name TEXT NOT NULL,
            type TEXT NOT NULL,
            weight REAL NOT NULL,
            max_score REAL NOT NULL,
            earned_score REAL,
            due_date TEXT,
            FOREIGN KEY (course_id) REFERENCES courses(id) ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE attendance (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            course_id INTEGER NOT NULL,
            date TEXT NOT NULL,
            status TEXT NOT NULL,
            FOREIGN KEY (course_id) REFERENCES courses(id) ON DELETE CASCADE
          )
        ''');

        await db.execute(
            'CREATE INDEX idx_courses_semester ON courses(semester_id)');
        await db.execute(
            'CREATE INDEX idx_assignments_course ON assignments(course_id)');
        await db.execute(
            'CREATE INDEX idx_attendance_course ON attendance(course_id)');
        await db.execute(
            'CREATE INDEX idx_semesters_dates ON semesters(start_date, end_date)');
      },
    );
  }

  // ————— Semesters CRUD —————
  Future<int> insertSemester(Semester s) async {
    final db = await database;
    return db.insert('semesters', s.toMap());
  }

  Future<List<Semester>> getSemesters() async {
    final db = await database;
    final list = await db.query('semesters', orderBy: 'start_date DESC');
    return list.map((m) => Semester.fromMap(m)).toList();
  }

  Future<Semester?> getSemesterById(int id) async {
    final db = await database;
    final list = await db.query('semesters', where: 'id = ?', whereArgs: [id]);
    if (list.isEmpty) return null;
    return Semester.fromMap(list.first);
  }

  /// Current semester: is_current = 1 or today between start_date and end_date
  Future<Semester?> getCurrentSemester() async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    var list = await db.query('semesters',
        where: 'is_current = 1', whereArgs: []);
    if (list.isNotEmpty) return Semester.fromMap(list.first);
    list = await db.query('semesters',
        where: 'start_date <= ? AND end_date >= ?', whereArgs: [now, now]);
    if (list.isEmpty) return null;
    return Semester.fromMap(list.first);
  }

  Future<int> updateSemester(Semester s) async {
    final db = await database;
    return db.update('semesters', s.toMap(), where: 'id = ?', whereArgs: [s.id]);
  }

  Future<int> deleteSemester(int id) async {
    final db = await database;
    return db.delete('semesters', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> setCurrentSemester(int id) async {
    final db = await database;
    await db.update('semesters', {'is_current': 0});
    await db.update('semesters', {'is_current': 1}, where: 'id = ?', whereArgs: [id]);
  }

  // ————— Courses CRUD —————
  Future<int> insertCourse(Course c) async {
    final db = await database;
    return db.insert('courses', c.toMap());
  }

  Future<List<Course>> getCoursesBySemester(int semesterId) async {
    final db = await database;
    final list = await db.query('courses',
        where: 'semester_id = ?', whereArgs: [semesterId], orderBy: 'name');
    return list.map((m) => Course.fromMap(m)).toList();
  }

  Future<Course?> getCourseById(int id) async {
    final db = await database;
    final list = await db.query('courses', where: 'id = ?', whereArgs: [id]);
    if (list.isEmpty) return null;
    return Course.fromMap(list.first);
  }

  Future<int> updateCourse(Course c) async {
    final db = await database;
    return db.update('courses', c.toMap(), where: 'id = ?', whereArgs: [c.id]);
  }

  Future<int> deleteCourse(int id) async {
    final db = await database;
    return db.delete('courses', where: 'id = ?', whereArgs: [id]);
  }

  // ————— Assignments CRUD —————
  Future<int> insertAssignment(Assignment a) async {
    final db = await database;
    return db.insert('assignments', a.toMap());
  }

  Future<List<Assignment>> getAssignmentsByCourse(int courseId) async {
    final db = await database;
    final list = await db.query('assignments',
        where: 'course_id = ?', whereArgs: [courseId], orderBy: 'due_date');
    return list.map((m) => Assignment.fromMap(m)).toList();
  }

  Future<Assignment?> getAssignmentById(int id) async {
    final db = await database;
    final list =
        await db.query('assignments', where: 'id = ?', whereArgs: [id]);
    if (list.isEmpty) return null;
    return Assignment.fromMap(list.first);
  }

  Future<int> updateAssignment(Assignment a) async {
    final db = await database;
    return db.update(
        'assignments', a.toMap(), where: 'id = ?', whereArgs: [a.id]);
  }

  Future<int> deleteAssignment(int id) async {
    final db = await database;
    return db.delete('assignments', where: 'id = ?', whereArgs: [id]);
  }

  // ————— Attendance CRUD —————
  Future<int> insertAttendance(Attendance a) async {
    final db = await database;
    return db.insert('attendance', a.toMap());
  }

  Future<List<Attendance>> getAttendanceByCourse(int courseId) async {
    final db = await database;
    final list = await db.query('attendance',
        where: 'course_id = ?', whereArgs: [courseId], orderBy: 'date DESC');
    return list.map((m) => Attendance.fromMap(m)).toList();
  }

  Future<int> deleteAttendance(int id) async {
    final db = await database;
    return db.delete('attendance', where: 'id = ?', whereArgs: [id]);
  }

  // ————— Grade calculation: weighted average for course —————
  // Formula: course_grade = SUM((earned_score / max_score) * weight) for each assignment.
  // We normalize by total weight of assignments that have earned_score (or by 100 if we treat weight as %).
  Future<double?> getCourseWeightedGrade(int courseId) async {
    final assignments = await getAssignmentsByCourse(courseId);
    if (assignments.isEmpty) return null;
    double sum = 0;
    double totalWeight = 0;
    for (final a in assignments) {
      if (a.maxScore <= 0) continue;
      final earned = a.earnedScore ?? 0;
      sum += (earned / a.maxScore) * a.weight;
      totalWeight += a.weight;
    }
    if (totalWeight == 0) return null;
    return sum / totalWeight * 100; // as percentage 0–100
  }

  // ————— GPA 4.0 scale —————
  // Letter grade → grade point: A=4, B=3, C=2, D=1, F=0 (or percentage: 90+ → 4, 80–89 → 3, 70–79 → 2, 60–69 → 1, <60 → 0)
  static double gradeToGpa(double percentage) {
    if (percentage >= 90) return 4.0;
    if (percentage >= 80) return 3.0;
    if (percentage >= 70) return 2.0;
    if (percentage >= 60) return 1.0;
    return 0.0;
  }

  /// Semester GPA: weighted by credits. GPA = SUM(grade_point * credits) / SUM(credits)
  Future<double?> getSemesterGpa(int semesterId) async {
    final courses = await getCoursesBySemester(semesterId);
    if (courses.isEmpty) return null;
    double sumPoints = 0;
    int totalCredits = 0;
    for (final c in courses) {
      final grade = await getCourseWeightedGrade(c.id!);
      if (grade == null) continue;
      final gpa = gradeToGpa(grade);
      sumPoints += gpa * c.credits;
      totalCredits += c.credits;
    }
    if (totalCredits == 0) return null;
    return sumPoints / totalCredits;
  }

  /// What-if: needed score on one assignment to achieve target course grade.
  /// current_contribution = SUM((earned/max)*weight) for already graded.
  /// remaining_weight = weight of the assignment we're calculating.
  /// target_contribution = target_grade (as 0–100) * (total_weight/100) so target_grade = target_contribution / total_weight * 100.
  /// For one assignment: needed_contribution = target_contribution - current_contribution.
  /// needed_score = needed_contribution / weight * max_score (for that assignment).
  Future<double?> neededScoreForTargetGrade(
    int courseId,
    int assignmentId,
    double targetGradePercent,
  ) async {
    final assignments = await getAssignmentsByCourse(courseId);
    final totalWeight =
        assignments.fold<double>(0, (s, a) => s + a.weight);
    if (totalWeight == 0) return null;
    final targetContribution = targetGradePercent / 100 * totalWeight;
    double currentContribution = 0;
    Assignment? targetAssignment;
    for (final a in assignments) {
      if (a.id == assignmentId) {
        targetAssignment = a;
        continue;
      }
      if (a.maxScore > 0 && a.earnedScore != null) {
        currentContribution += (a.earnedScore! / a.maxScore) * a.weight;
      }
    }
    if (targetAssignment == null) return null;
    final neededContribution = targetContribution - currentContribution;
    if (targetAssignment.weight == 0) return null;
    final neededRatio = neededContribution / targetAssignment.weight;
    return neededRatio * targetAssignment.maxScore;
  }

  /// Attendance percentage: present / total * 100 (late can count as 0.5 present if you want; here present=100%, late=50%, absent=0%)
  Future<double?> getAttendancePercentage(int courseId) async {
    final list = await getAttendanceByCourse(courseId);
    if (list.isEmpty) return null;
    double present = 0;
    for (final a in list) {
      switch (a.status) {
        case AttendanceStatus.present:
          present += 1;
          break;
        case AttendanceStatus.late:
          present += 0.5;
          break;
        case AttendanceStatus.absent:
          break;
      }
    }
    return (present / list.length) * 100;
  }

  // ————— Statistics —————
  /// GPA trend: list of (semester_id, semester_name, gpa) ordered by date
  Future<List<Map<String, dynamic>>> getGpaTrend() async {
    final semesters = await getSemesters();
    final result = <Map<String, dynamic>>[];
    for (final s in semesters) {
      final gpa = await getSemesterGpa(s.id!);
      result.add({
        'semester_id': s.id,
        'name': s.name,
        'gpa': gpa,
      });
    }
    return result;
  }

  /// Grade distribution for a semester: count of courses in each letter band
  Future<Map<String, int>> getGradeDistribution(int semesterId) async {
    final courses = await getCoursesBySemester(semesterId);
    final dist = <String, int>{
      'A': 0,
      'B': 0,
      'C': 0,
      'D': 0,
      'F': 0,
    };
    for (final c in courses) {
      final g = await getCourseWeightedGrade(c.id!);
      if (g == null) continue;
      if (g >= 90) {
        dist['A'] = dist['A']! + 1;
      } else if (g >= 80) {
        dist['B'] = dist['B']! + 1;
      } else if (g >= 70) {
        dist['C'] = dist['C']! + 1;
      } else if (g >= 60) {
        dist['D'] = dist['D']! + 1;
      } else {
        dist['F'] = dist['F']! + 1;
      }
    }
    return dist;
  }

  Future<void> close() async {
    final db = _db;
    if (db != null) {
      await db.close();
      _db = null;
    }
  }
}
