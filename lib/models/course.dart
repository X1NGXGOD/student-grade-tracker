class Course {
  final int? id;
  final int semesterId;
  final String name;
  final String code;
  final int credits;
  final String instructor;
  final int color; // stored as int for SQLite
  final double? targetGrade;

  const Course({
    this.id,
    required this.semesterId,
    required this.name,
    required this.code,
    required this.credits,
    required this.instructor,
    required this.color,
    this.targetGrade,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'semester_id': semesterId,
      'name': name,
      'code': code,
      'credits': credits,
      'instructor': instructor,
      'color': color,
      'target_grade': targetGrade,
    };
  }

  factory Course.fromMap(Map<String, dynamic> map) {
    return Course(
      id: map['id'] as int?,
      semesterId: map['semester_id'] as int,
      name: map['name'] as String,
      code: map['code'] as String,
      credits: map['credits'] as int,
      instructor: map['instructor'] as String,
      color: map['color'] as int,
      targetGrade: map['target_grade'] != null
          ? (map['target_grade'] as num).toDouble()
          : null,
    );
  }

  Course copyWith({
    int? id,
    int? semesterId,
    String? name,
    String? code,
    int? credits,
    String? instructor,
    int? color,
    double? targetGrade,
  }) {
    return Course(
      id: id ?? this.id,
      semesterId: semesterId ?? this.semesterId,
      name: name ?? this.name,
      code: code ?? this.code,
      credits: credits ?? this.credits,
      instructor: instructor ?? this.instructor,
      color: color ?? this.color,
      targetGrade: targetGrade ?? this.targetGrade,
    );
  }
}
