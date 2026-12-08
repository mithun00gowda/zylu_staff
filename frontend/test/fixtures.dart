import 'dart:convert';

Map<String, dynamic> employeeJson({
  int id = 1,
  String name = 'Ananya Rao',
  bool active = true,
  int years = 8,
  bool highlighted = true,
  String joined = '2018-03-12',
}) => {
  'id': id,
  'employee_code': 'ZY-${id.toString().padLeft(4, '0')}',
  'name': name,
  'email': '${name.toLowerCase().replaceAll(' ', '.')}@example.com',
  'phone': '+91 9845000000',
  'designation': 'Senior Stylist',
  'branch': 'Indiranagar',
  'joining_date': joined,
  'is_active': active,
  'years_of_service': years,
  'is_highlighted': highlighted,
};

/// Like the real API, `meta` counts the whole directory ([all]), not the filtered [data].
String listResponse(List<Map<String, dynamic>> data, {List<Map<String, dynamic>>? all}) {
  final everyone = all ?? data;
  return jsonEncode({
    'data': data,
    'meta': {
      'total': everyone.length,
      'active': everyone.where((e) => e['is_active'] == true).length,
      'inactive': everyone.where((e) => e['is_active'] == false).length,
      'highlighted': everyone.where((e) => e['is_highlighted'] == true).length,
    },
  });
}

Map<String, dynamic> dashboardJson(List<Map<String, dynamic>> employees) {
  final active = employees.where((e) => e['is_active'] == true).length;
  return {
    'kpis': {
      'total': employees.length,
      'active': active,
      'inactive': employees.length - active,
      'highlighted': employees.where((e) => e['is_highlighted'] == true).length,
      'avg_tenure_years': 4, // PHP sends whole floats as ints: model must accept num
      'new_hires_90d': 1,
    },
    'by_branch': [
      {'branch': 'Indiranagar', 'total': employees.length, 'highlighted': 1},
    ],
    'by_designation': [
      {'designation': 'Senior Stylist', 'total': employees.length},
    ],
    'tenure_buckets': [
      {'label': '<1', 'count': 0},
      {'label': '1–2', 'count': 1},
      {'label': '3–4', 'count': 0},
      {'label': '5–9', 'count': 2},
      {'label': '10+', 'count': 1},
    ],
    'hires_by_year': [
      for (var y = 2017; y <= 2026; y++) {'year': y, 'count': y % 3},
    ],
    'upcoming_milestones': [
      {
        'employee': employeeJson(id: 2, name: 'Arjun Reddy', highlighted: false, years: 5),
        'milestone_date': '2026-12-09',
        'days_until': 1,
      },
    ],
    'recent_hires': [employeeJson(id: 9, name: 'Rohan Kapoor', highlighted: false, years: 0)],
  };
}
