<?php

namespace Tests\Feature;

use App\Models\Employee;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\TestCase;

class DashboardApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Carbon::setTestNow('2026-06-15 10:00:00');
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();
        parent::tearDown();
    }

    public function test_dashboard_aggregates(): void
    {
        $f = Employee::factory();
        $f->create(['branch' => 'Indiranagar', 'designation' => 'Hair Stylist', 'joining_date' => '2015-01-10']); // 11y, highlighted
        $f->create(['branch' => 'Indiranagar', 'designation' => 'Hair Stylist', 'joining_date' => '2021-06-15']); // exactly 5y → milestone tomorrow
        $f->create(['branch' => 'Whitefield', 'designation' => 'Receptionist', 'joining_date' => '2026-05-01']);  // new hire
        $f->inactive()->create(['branch' => 'Whitefield', 'designation' => 'Spa Therapist', 'joining_date' => '2012-03-01']); // 14y inactive

        $res = $this->getJson('/api/dashboard')->assertOk();

        $res->assertJsonPath('data.kpis.total', 4)
            ->assertJsonPath('data.kpis.active', 3)
            ->assertJsonPath('data.kpis.inactive', 1)
            ->assertJsonPath('data.kpis.highlighted', 1)
            ->assertJsonPath('data.kpis.new_hires_90d', 1);

        $this->assertEqualsWithDelta(5.5, $res->json('data.kpis.avg_tenure_years'), 0.1); // (11.4 + 5 + 0.1) / 3

        $this->assertSame(
            [['branch' => 'Indiranagar', 'total' => 2, 'highlighted' => 1], ['branch' => 'Whitefield', 'total' => 2, 'highlighted' => 0]],
            $res->json('data.by_branch'),
        );
        $res->assertJsonPath('data.by_designation.0', ['designation' => 'Hair Stylist', 'total' => 2]);

        $buckets = collect($res->json('data.tenure_buckets'))->pluck('count', 'label')->all();
        $this->assertSame(['<1' => 1, '1–2' => 0, '3–4' => 0, '5–9' => 1, '10+' => 2], $buckets);

        $years = collect($res->json('data.hires_by_year'));
        $this->assertCount(10, $years);
        $this->assertSame([2017, 2026], [$years->first()['year'], $years->last()['year']]);
        $this->assertSame(1, $years->firstWhere('year', 2021)['count']);
        $this->assertSame(0, $years->firstWhere('year', 2020)['count']); // zero-filled

        $res->assertJsonCount(1, 'data.upcoming_milestones')
            ->assertJsonPath('data.upcoming_milestones.0.milestone_date', '2026-06-16')
            ->assertJsonPath('data.upcoming_milestones.0.days_until', 1)
            ->assertJsonPath('data.recent_hires.0.joining_date', '2026-05-01');
    }

    public function test_lookups_merge_defaults_with_db_values(): void
    {
        Employee::factory()->create(['branch' => 'JP Nagar', 'designation' => 'Barber']);

        $this->getJson('/api/lookups')->assertOk()
            ->assertJsonFragment(['JP Nagar'])
            ->assertJsonFragment(['Indiranagar'])
            ->assertJsonFragment(['Barber'])
            ->assertJsonFragment(['Receptionist']);
    }

    public function test_branch_designation_filters_and_sort(): void
    {
        $f = Employee::factory();
        $f->create(['name' => 'B', 'branch' => 'Whitefield', 'designation' => 'Receptionist', 'joining_date' => '2020-01-01']);
        $f->create(['name' => 'A', 'branch' => 'Whitefield', 'designation' => 'Hair Stylist', 'joining_date' => '2024-01-01']);
        $f->create(['name' => 'C', 'branch' => 'Indiranagar', 'designation' => 'Hair Stylist', 'joining_date' => '2010-01-01']);

        $this->getJson('/api/employees?branch=Whitefield')->assertJsonCount(2, 'data');
        $this->getJson('/api/employees?branch=Whitefield&designation=Hair%20Stylist')
            ->assertJsonCount(1, 'data')->assertJsonPath('data.0.name', 'A');

        $names = fn (string $sort) => collect($this->getJson("/api/employees?sort=$sort")->json('data'))->pluck('name')->all();
        $this->assertSame(['A', 'B', 'C'], $names('name'));
        $this->assertSame(['C', 'B', 'A'], $names('-name'));
        $this->assertSame(['C', 'B', 'A'], $names('joining_date'));   // longest-serving first
        $this->assertSame(['A', 'B', 'C'], $names('-joining_date'));  // newest first

        $this->getJson('/api/employees?sort=salary')->assertStatus(422);
    }
}
