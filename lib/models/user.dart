class UserProfile {
  final String id;
  final String email;
  final String? phone;
  final String fullName;
  final String firstName;
  final String lastName;
  final String role;
  final String? avatar;
  final String? department;
  final String? grade;
  final String? section;
  final String? studentId;
  final String? teacherId;
  final String? rollNumber;
  final List<String>? subjects;
  final List<String>? assignedClasses;
  final List<String>? classTeacherClasses;
  final List<String>? qualifications;
  final String preferredLanguage;
  final String? orgId;
  final String? orgName;
  final String? orgLogoUrl;

  UserProfile({
    required this.id,
    required this.email,
    this.phone,
    required this.fullName,
    required this.firstName,
    this.lastName = '',
    required this.role,
    this.avatar,
    this.department,
    this.grade,
    this.section,
    this.studentId,
    this.teacherId,
    this.rollNumber,
    this.subjects,
    this.assignedClasses,
    this.classTeacherClasses,
    this.qualifications,
    this.preferredLanguage = 'en',
    this.orgId,
    this.orgName,
    this.orgLogoUrl,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      fullName: json['full_name']?.toString() ?? '',
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString() ?? '',
      role: json['role']?.toString() ?? 'student',
      avatar: json['avatar']?.toString(),
      department: json['department']?.toString(),
      grade: json['grade']?.toString(),
      section: json['section']?.toString(),
      studentId: json['student_id']?.toString(),
      teacherId: json['teacher_id']?.toString(),
      rollNumber: json['roll_number']?.toString(),
      subjects: _parseStringList(json['subjects']),
      assignedClasses: _parseStringList(json['assigned_classes']),
      classTeacherClasses: _parseStringList(json['class_teacher_classes']),
      qualifications: _parseStringList(json['qualifications']),
      preferredLanguage: json['preferred_language']?.toString() ?? 'en',
      orgId: json['org_id']?.toString(),
      orgName: json['org_name']?.toString(),
      orgLogoUrl: json['org_logo_url']?.toString(),
    );
  }

  static List<String>? _parseStringList(dynamic raw) {
    if (raw is! List) return null;
    return raw.map((e) => e?.toString() ?? '').where((s) => s.isNotEmpty).toList();
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'phone': phone,
      'full_name': fullName,
      'first_name': firstName,
      'last_name': lastName,
      'role': role,
      'avatar': avatar,
      'department': department,
      'grade': grade,
      'section': section,
      'student_id': studentId,
      'teacher_id': teacherId,
      'roll_number': rollNumber,
      'subjects': subjects,
      'assigned_classes': assignedClasses,
      'class_teacher_classes': classTeacherClasses,
      'qualifications': qualifications,
      'preferred_language': preferredLanguage,
      'org_id': orgId,
      'org_name': orgName,
      'org_logo_url': orgLogoUrl,
    };
  }
}
