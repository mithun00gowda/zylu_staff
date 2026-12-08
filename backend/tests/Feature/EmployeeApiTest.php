<?php

namespace Tests\Feature;

use App\Models\Employee;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class EmployeeApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        // Freeze "today" so the date edge cases can't flip around midnight.
        Carbon::setTestNow('2026-06-15 10:00:00');
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();
        parent::tearDown();
    }

    /** BR-2 edge cases: [joining_date, is_active, expected is_highlighted, expected years]. */
    public static function highlightCases(): array
    {
        return [
            'active, exactly 5 years'     => ['2021-06-15', true,  false, 5],
            'active, 5 years + 1 day'     => ['2021-06-14', true,  true,  5],
            'active, 1 day short of 5y'   => ['2021-06-16', true,  false, 4],
            'active, 10 years'            => ['2016-01-01', true,  true,  10],
            'inactive, 10 years'          => ['2016-01-01', false, false, 10],
            'active, joined today'        => ['2026-06-15', true,  false, 0],
        ];
    }

    #[DataProvider('highlightCases')]
    public function test_highlight_rule_and_years_of_service(string $joined, bool $active, bool $highlighted, int $years): void
    {
        $employee = Employee::factory()->create(['joining_date' => $joined, 'is_active' => $active]);

        $this->getJson("/api/employees/{$employee->id}")
            ->assertOk()
            ->assertJsonPath('data.is_highlighted', $highlighted)
            ->assertJsonPath('data.years_of_service', $years);

        // The DB scope must agree with the PHP accessor.
        $this->assertSame($highlighted, Employee::highlighted()->whereKey($employee->id)->exists());
    }

    public function test_index_lists_all_employees_sorted_by_name_with_meta(): void
    {
        Employee::factory()->joined(Carbon::parse('2015-01-01'))->create(['name' => 'Zara']);
        Employee::factory()->joined(Carbon::parse('2024-01-01'))->create(['name' => 'Aman']);
        Employee::factory()->inactive()->joined(Carbon::parse('2010-01-01'))->create(['name' => 'Mira']);

        $this->getJson('/api/employees')
            ->assertOk()
            ->assertJsonCount(3, 'data')
            ->assertJsonPath('data.0.name', 'Aman')
            ->assertJsonPath('data.2.name', 'Zara')
            ->assertJsonStructure(['data' => [[
                'id', 'employee_code', 'name', 'email', 'phone', 'designation', 'branch',
                'joining_date', 'is_active', 'years_of_service', 'is_highlighted',
            ]]])
            ->assertJsonPath('meta', ['total' => 3, 'active' => 2, 'inactive' => 1, 'highlighted' => 1]);
    }

    public function test_filters(): void
    {
        Employee::factory()->joined(Carbon::parse('2015-01-01'))->create(['name' => 'Veteran Active', 'designation' => 'Senior Stylist']);
        Employee::factory()->joined(Carbon::parse('2024-01-01'))->create(['name' => 'New Active', 'designation' => 'Receptionist']);
        Employee::factory()->inactive()->joined(Carbon::parse('2010-01-01'))->create(['name' => 'Veteran Gone', 'designation' => 'Spa Therapist']);

        $this->getJson('/api/employees?status=active')->assertJsonCount(2, 'data');
        $this->getJson('/api/employees?status=inactive')->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Veteran Gone');
        $this->getJson('/api/employees?highlighted=1')->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Veteran Active')
            ->assertJsonPath('meta.total', 3); // meta ignores filters
        $this->getJson('/api/employees?search=stylist')->assertJsonCount(1, 'data');
        $this->getJson('/api/employees?status=bogus')->assertStatus(422);
    }

    public function test_show_missing_employee_returns_json_404(): void
    {
        $this->getJson('/api/employees/999')->assertNotFound()->assertExactJson(['message' => 'Resource not found.']);
    }

    public function test_store_validates_and_creates(): void
    {
        $this->postJson('/api/employees', [])->assertStatus(422)
            ->assertJsonValidationErrors(['employee_code', 'name', 'email', 'designation', 'joining_date']);

        $this->postJson('/api/employees', [
            'employee_code' => 'ZY-9000', 'name' => 'Future Joiner', 'email' => 'f@example.com',
            'designation' => 'Stylist', 'joining_date' => '2027-01-01',
        ])->assertStatus(422)->assertJsonValidationErrors(['joining_date']);

        $this->postJson('/api/employees', [
            'employee_code' => 'ZY-9001', 'name' => 'New Hire', 'email' => 'new@example.com',
            'designation' => 'Stylist', 'joining_date' => '2019-02-01',
        ])->assertCreated()
            ->assertJsonPath('data.is_active', true)
            ->assertJsonPath('data.is_highlighted', true);
    }

    public function test_update_and_delete(): void
    {
        $employee = Employee::factory()->joined(Carbon::parse('2015-01-01'))->create();

        $this->putJson("/api/employees/{$employee->id}", ['is_active' => false])
            ->assertOk()
            ->assertJsonPath('data.is_highlighted', false);

        // Unique email check ignores the employee's own row.
        $this->putJson("/api/employees/{$employee->id}", ['email' => $employee->email])->assertOk();

        $this->deleteJson("/api/employees/{$employee->id}")->assertNoContent();
        $this->assertDatabaseMissing('employees', ['id' => $employee->id]);
    }
}
