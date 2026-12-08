<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\EmployeeResource;
use App\Models\Employee;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Carbon;
use Illuminate\Support\Collection;

/**
 * FR-14: dashboard aggregates.
 *
 * Aggregation runs in PHP over the (small) staff table on purpose: it reuses the
 * model's BR-1/BR-2 accessors, so the highlight rule exists in one place, and it
 * avoids date SQL that differs between SQLite and MySQL.
 */
class DashboardController extends Controller
{
    private const TENURE_BUCKETS = [
        ['label' => '<1', 'min' => 0, 'max' => 0],
        ['label' => '1–2', 'min' => 1, 'max' => 2],
        ['label' => '3–4', 'min' => 3, 'max' => 4],
        ['label' => '5–9', 'min' => 5, 'max' => 9],
        ['label' => '10+', 'min' => 10, 'max' => PHP_INT_MAX],
    ];

    public function __invoke(): JsonResponse
    {
        $today = Carbon::today();
        $all = Employee::query()->orderBy('name')->get();
        $active = $all->where('is_active', true);

        return response()->json([
            'data' => [
                'kpis' => [
                    'total' => $all->count(),
                    'active' => $active->count(),
                    'inactive' => $all->count() - $active->count(),
                    'highlighted' => $all->where('is_highlighted', true)->count(),
                    'avg_tenure_years' => $active->isEmpty() ? 0.0 : round(
                        $active->avg(fn (Employee $e) => $e->joining_date->diffInDays($today) / 365.25), 1
                    ),
                    'new_hires_90d' => $all->filter(fn (Employee $e) => $e->joining_date->gte($today->copy()->subDays(90)))->count(),
                ],
                'by_branch' => $this->byBranch($all),
                'by_designation' => $all->countBy('designation')
                    ->map(fn ($total, $designation) => ['designation' => $designation, 'total' => $total])
                    ->sortBy([['total', 'desc'], ['designation', 'asc']])->values(),
                'tenure_buckets' => collect(self::TENURE_BUCKETS)->map(fn ($b) => [
                    'label' => $b['label'],
                    'count' => $all->filter(fn (Employee $e) => $e->years_of_service >= $b['min'] && $e->years_of_service <= $b['max'])->count(),
                ]),
                'hires_by_year' => collect(range($today->year - 9, $today->year))->map(fn (int $year) => [
                    'year' => $year,
                    'count' => $all->filter(fn (Employee $e) => $e->joining_date->year === $year)->count(),
                ]),
                'upcoming_milestones' => $active
                    ->reject(fn (Employee $e) => $e->is_highlighted)
                    ->map(fn (Employee $e) => ['employee' => $e, 'starts' => $e->highlightStartsOn()])
                    ->filter(fn ($row) => $row['starts']->lte($today->copy()->addDays(90)))
                    ->sortBy(fn ($row) => $row['starts']->timestamp)
                    ->values()
                    ->map(fn ($row) => [
                        'employee' => new EmployeeResource($row['employee']),
                        'milestone_date' => $row['starts']->toDateString(),
                        'days_until' => (int) $today->diffInDays($row['starts']),
                    ]),
                'recent_hires' => EmployeeResource::collection(
                    $all->sortByDesc(fn (Employee $e) => $e->joining_date->timestamp)->take(5)->values()
                ),
            ],
        ]);
    }

    private function byBranch(Collection $all): Collection
    {
        return $all->groupBy(fn (Employee $e) => $e->branch ?? 'Unassigned')
            ->map(fn (Collection $group, string $branch) => [
                'branch' => $branch,
                'total' => $group->count(),
                'highlighted' => $group->where('is_highlighted', true)->count(),
            ])
            ->sortBy([['total', 'desc'], ['branch', 'asc']])->values(); // name breaks ties → stable order
    }
}
