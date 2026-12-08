import '../../employees/data/employee.dart';

/// FR-14: everything here is computed by the backend.
class DashboardData {
  const DashboardData({
    required this.kpis,
    required this.byBranch,
    required this.byDesignation,
    required this.tenureBuckets,
    required this.hiresByYear,
    required this.upcomingMilestones,
    required this.recentHires,
  });

  final DashboardKpis kpis;
  final List<BranchCount> byBranch;
  final List<LabeledCount> byDesignation;
  final List<LabeledCount> tenureBuckets;
  final List<YearCount> hiresByYear;
  final List<Milestone> upcomingMilestones;
  final List<Employee> recentHires;

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> list(String key) => (json[key] as List).cast<Map<String, dynamic>>();
    return DashboardData(
      kpis: DashboardKpis.fromJson(json['kpis'] as Map<String, dynamic>),
      byBranch: list('by_branch').map(BranchCount.fromJson).toList(),
      byDesignation: list('by_designation')
          .map((j) => LabeledCount(j['designation'] as String, j['total'] as int))
          .toList(),
      tenureBuckets: list('tenure_buckets').map((j) => LabeledCount(j['label'] as String, j['count'] as int)).toList(),
      hiresByYear: list('hires_by_year').map((j) => YearCount(j['year'] as int, j['count'] as int)).toList(),
      upcomingMilestones: list('upcoming_milestones').map(Milestone.fromJson).toList(),
      recentHires: list('recent_hires').map(Employee.fromJson).toList(),
    );
  }
}

class DashboardKpis {
  const DashboardKpis({
    required this.total,
    required this.active,
    required this.inactive,
    required this.highlighted,
    required this.avgTenureYears,
    required this.newHires90d,
  });

  final int total;
  final int active;
  final int inactive;
  final int highlighted;
  final double avgTenureYears;
  final int newHires90d;

  factory DashboardKpis.fromJson(Map<String, dynamic> j) => DashboardKpis(
    total: j['total'] as int,
    active: j['active'] as int,
    inactive: j['inactive'] as int,
    highlighted: j['highlighted'] as int,
    // PHP's json_encode writes 4.0 as 4, so accept any number.
    avgTenureYears: (j['avg_tenure_years'] as num).toDouble(),
    newHires90d: j['new_hires_90d'] as int,
  );
}

class BranchCount {
  const BranchCount(this.branch, this.total, this.highlighted);

  final String branch;
  final int total;
  final int highlighted;

  int get others => total - highlighted;

  factory BranchCount.fromJson(Map<String, dynamic> j) =>
      BranchCount(j['branch'] as String, j['total'] as int, j['highlighted'] as int);
}

class LabeledCount {
  const LabeledCount(this.label, this.count);

  final String label;
  final int count;
}

class YearCount {
  const YearCount(this.year, this.count);

  final int year;
  final int count;
}

class Milestone {
  const Milestone(this.employee, this.milestoneDate, this.daysUntil);

  final Employee employee;
  final DateTime milestoneDate;
  final int daysUntil;

  factory Milestone.fromJson(Map<String, dynamic> j) => Milestone(
    Employee.fromJson(j['employee'] as Map<String, dynamic>),
    DateTime.parse(j['milestone_date'] as String),
    j['days_until'] as int,
  );
}
