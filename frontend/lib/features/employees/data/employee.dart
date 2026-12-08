/// SPEC §6. `yearsOfService` and `isHighlighted` come from the API (BR-3):
/// the app never recomputes the 5-year rule.
class Employee {
  const Employee({
    required this.id,
    required this.employeeCode,
    required this.name,
    required this.email,
    required this.designation,
    required this.joiningDate,
    required this.isActive,
    required this.yearsOfService,
    required this.isHighlighted,
    this.phone,
    this.branch,
  });

  final int id;
  final String employeeCode;
  final String name;
  final String email;
  final String? phone;
  final String designation;
  final String? branch;
  final DateTime joiningDate;
  final bool isActive;
  final int yearsOfService;
  final bool isHighlighted;

  factory Employee.fromJson(Map<String, dynamic> json) => Employee(
    id: json['id'] as int,
    employeeCode: json['employee_code'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    phone: json['phone'] as String?,
    designation: json['designation'] as String,
    branch: json['branch'] as String?,
    joiningDate: DateTime.parse(json['joining_date'] as String),
    isActive: json['is_active'] as bool,
    yearsOfService: json['years_of_service'] as int,
    isHighlighted: json['is_highlighted'] as bool,
  );

  Employee copyWith({bool? isActive}) => Employee(
    id: id,
    employeeCode: employeeCode,
    name: name,
    email: email,
    phone: phone,
    designation: designation,
    branch: branch,
    joiningDate: joiningDate,
    isActive: isActive ?? this.isActive,
    yearsOfService: yearsOfService,
    isHighlighted: isHighlighted,
  );

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = parts.first[0];
    final last = parts.length > 1 ? parts.last[0] : '';
    return (first + last).toUpperCase();
  }
}

/// Counts for the whole directory (not affected by filters).
class EmployeeMeta {
  const EmployeeMeta({required this.total, required this.active, required this.inactive, required this.highlighted});

  final int total;
  final int active;
  final int inactive;
  final int highlighted;

  factory EmployeeMeta.fromJson(Map<String, dynamic> json) => EmployeeMeta(
    total: json['total'] as int,
    active: json['active'] as int,
    inactive: json['inactive'] as int,
    highlighted: json['highlighted'] as int,
  );
}

class EmployeeListResult {
  const EmployeeListResult({required this.employees, required this.meta});

  final List<Employee> employees;
  final EmployeeMeta meta;

  factory EmployeeListResult.fromJson(Map<String, dynamic> json) => EmployeeListResult(
    employees: (json['data'] as List).map((e) => Employee.fromJson(e as Map<String, dynamic>)).toList(),
    meta: EmployeeMeta.fromJson(json['meta'] as Map<String, dynamic>),
  );
}

/// Values the add/edit form sends (FR-18). Field names match the API.
class EmployeeInput {
  const EmployeeInput({
    required this.employeeCode,
    required this.name,
    required this.email,
    required this.designation,
    required this.joiningDate,
    required this.isActive,
    this.phone,
    this.branch,
  });

  final String employeeCode;
  final String name;
  final String email;
  final String? phone;
  final String designation;
  final String? branch;
  final DateTime joiningDate;
  final bool isActive;

  Map<String, dynamic> toJson() => {
    'employee_code': employeeCode,
    'name': name,
    'email': email,
    'phone': (phone == null || phone!.trim().isEmpty) ? null : phone!.trim(),
    'designation': designation,
    'branch': branch,
    'joining_date': _date(joiningDate),
    'is_active': isActive,
  };

  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// Options for filters and the form (FR-16).
class Lookups {
  const Lookups({this.branches = const [], this.designations = const []});

  final List<String> branches;
  final List<String> designations;

  factory Lookups.fromJson(Map<String, dynamic> json) => Lookups(
    branches: (json['branches'] as List).cast<String>(),
    designations: (json['designations'] as List).cast<String>(),
  );
}
