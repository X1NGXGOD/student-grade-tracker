enum AssignmentType { exam, quiz, homework }

extension AssignmentTypeExt on AssignmentType {
  String get value {
    switch (this) {
      case AssignmentType.exam:
        return 'exam';
      case AssignmentType.quiz:
        return 'quiz';
      case AssignmentType.homework:
        return 'homework';
    }
  }

  static AssignmentType fromString(String s) {
    switch (s) {
      case 'exam':
        return AssignmentType.exam;
      case 'quiz':
        return AssignmentType.quiz;
      case 'homework':
        return AssignmentType.homework;
      default:
        return AssignmentType.homework;
    }
  }
}

class Assignment {
  final int? id;
  final int courseId;
  final String name;
  final AssignmentType type;
  final double weight; // % of final grade (e.g. 30 for 30%)
  final double maxScore;
  final double? earnedScore;
  final DateTime? dueDate;

  const Assignment({
    this.id,
    required this.courseId,
    required this.name,
    required this.type,
    required this.weight,
    required this.maxScore,
    this.earnedScore,
    this.dueDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'course_id': courseId,
      'name': name,
      'type': type.value,
      'weight': weight,
      'max_score': maxScore,
      'earned_score': earnedScore,
      'due_date': dueDate?.toIso8601String(),
    };
  }

  factory Assignment.fromMap(Map<String, dynamic> map) {
    return Assignment(
      id: map['id'] as int?,
      courseId: map['course_id'] as int,
      name: map['name'] as String,
      type: AssignmentTypeExt.fromString(map['type'] as String),
      weight: (map['weight'] as num).toDouble(),
      maxScore: (map['max_score'] as num).toDouble(),
      earnedScore: map['earned_score'] != null
          ? (map['earned_score'] as num).toDouble()
          : null,
      dueDate: map['due_date'] != null
          ? DateTime.parse(map['due_date'] as String)
          : null,
    );
  }

  Assignment copyWith({
    int? id,
    int? courseId,
    String? name,
    AssignmentType? type,
    double? weight,
    double? maxScore,
    double? earnedScore,
    DateTime? dueDate,
  }) {
    return Assignment(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      name: name ?? this.name,
      type: type ?? this.type,
      weight: weight ?? this.weight,
      maxScore: maxScore ?? this.maxScore,
      earnedScore: earnedScore ?? this.earnedScore,
      dueDate: dueDate ?? this.dueDate,
    );
  }
}
