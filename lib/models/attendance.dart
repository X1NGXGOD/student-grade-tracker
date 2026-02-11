enum AttendanceStatus { present, absent, late }

extension AttendanceStatusExt on AttendanceStatus {
  String get value {
    switch (this) {
      case AttendanceStatus.present:
        return 'present';
      case AttendanceStatus.absent:
        return 'absent';
      case AttendanceStatus.late:
        return 'late';
    }
  }

  static AttendanceStatus fromString(String s) {
    switch (s) {
      case 'present':
        return AttendanceStatus.present;
      case 'absent':
        return AttendanceStatus.absent;
      case 'late':
        return AttendanceStatus.late;
      default:
        return AttendanceStatus.absent;
    }
  }
}

class Attendance {
  final int? id;
  final int courseId;
  final DateTime date;
  final AttendanceStatus status;

  const Attendance({
    this.id,
    required this.courseId,
    required this.date,
    required this.status,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'course_id': courseId,
      'date': date.toIso8601String().split('T').first,
      'status': status.value,
    };
  }

  factory Attendance.fromMap(Map<String, dynamic> map) {
    return Attendance(
      id: map['id'] as int?,
      courseId: map['course_id'] as int,
      date: DateTime.parse(map['date'] as String),
      status: AttendanceStatusExt.fromString(map['status'] as String),
    );
  }
}
