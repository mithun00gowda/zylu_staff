<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Scope;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Casts\Attribute;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

class Employee extends Model
{
    /** @use HasFactory<\Database\Factories\EmployeeFactory> */
    use HasFactory;

    /** Number of service years an active employee must EXCEED to be highlighted (BR-2). */
    public const HIGHLIGHT_YEARS = 5;

    /** Default options for forms/filters (merged with whatever exists in the DB). */
    public const BRANCHES = ['Indiranagar', 'Koramangala', 'HSR Layout', 'Whitefield'];

    public const DESIGNATIONS = [
        'Store Manager', 'Senior Stylist', 'Hair Stylist', 'Spa Therapist',
        'Skin Specialist', 'Makeup Artist', 'Nail Technician', 'Receptionist',
    ];

    /** Allowed values for ?sort= (FR-16). */
    public const SORTS = ['name', '-name', 'joining_date', '-joining_date'];

    /** Mirror the DB default so a freshly created model reports is_active=true before a reload. */
    protected $attributes = [
        'is_active' => true,
    ];

    protected $fillable = [
        'employee_code',
        'name',
        'email',
        'phone',
        'designation',
        'branch',
        'joining_date',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'joining_date' => 'date',
            'is_active' => 'boolean',
        ];
    }

    /**
     * Latest joining date that still counts as "more than 5 years" is the day
     * before this cutoff. Joining exactly on the cutoff = exactly 5 years = not highlighted.
     */
    public static function highlightCutoff(): Carbon
    {
        return Carbon::today()->subYears(self::HIGHLIGHT_YEARS);
    }

    /** BR-1: whole years between joining_date and today. */
    protected function yearsOfService(): Attribute
    {
        return Attribute::get(
            fn () => max(0, (int) floor($this->joining_date->diffInYears(Carbon::today())))
        );
    }

    /** BR-2: active AND joined strictly before (today − 5 years). */
    protected function isHighlighted(): Attribute
    {
        return Attribute::get(
            fn () => $this->is_active && $this->joining_date->lt(self::highlightCutoff())
        );
    }

    /** Same rule as isHighlighted, as a DB query (used by ?highlighted=1 and meta counts). */
    #[Scope]
    protected function highlighted(Builder $query): void
    {
        $query->where('is_active', true)
            ->whereDate('joining_date', '<', self::highlightCutoff()->toDateString());
    }

    /** First day this employee counts as highlighted: joining_date + 5 years + 1 day. */
    public function highlightStartsOn(): Carbon
    {
        return $this->joining_date->copy()->addYears(self::HIGHLIGHT_YEARS)->addDay();
    }

    #[Scope]
    protected function sorted(Builder $query, ?string $sort): void
    {
        $sort = in_array($sort, self::SORTS, true) ? $sort : 'name';
        $column = ltrim($sort, '-');
        $query->orderBy($column, str_starts_with($sort, '-') ? 'desc' : 'asc')
            ->orderBy('name'); // stable tie-breaker
    }

    #[Scope]
    protected function search(Builder $query, ?string $term): void
    {
        $term = trim((string) $term);
        if ($term === '') {
            return;
        }

        $query->where(function (Builder $q) use ($term) {
            $like = '%'.$term.'%';
            $q->where('name', 'like', $like)
                ->orWhere('employee_code', 'like', $like)
                ->orWhere('designation', 'like', $like);
        });
    }
}
