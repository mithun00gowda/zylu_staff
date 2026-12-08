<?php

namespace Database\Seeders;

use App\Models\Employee;
use Illuminate\Database\Seeder;
use Illuminate\Support\Carbon;

/**
 * FR-4: realistic salon staff. Dates are relative to today, so every BR-2 case
 * exists no matter when the seeder runs.
 */
class EmployeeSeeder extends Seeder
{
    public function run(): void
    {
        $t = Carbon::today();

        // [name, designation, branch, joining_date, is_active]
        $staff = [
            // Active, > 5 years → highlighted
            ['Ananya Rao',       'Senior Stylist',   'Indiranagar', $t->copy()->subYears(8)->subMonths(3), true],
            ['Vikram Shetty',    'Store Manager',    'Koramangala', $t->copy()->subYears(11)->subMonths(1), true],
            ['Priya Nair',       'Spa Therapist',    'Indiranagar', $t->copy()->subYears(6)->subDays(20), true],
            ['Rahul Verma',      'Hair Stylist',     'HSR Layout',  $t->copy()->subYears(7), true],
            ['Meera Iyer',       'Skin Specialist',  'Whitefield',  $t->copy()->subYears(9)->subMonths(6), true],
            ['Farhan Qureshi',   'Senior Stylist',   'Koramangala', $t->copy()->subYears(5)->subMonths(2), true],
            ['Divya Menon',      'Makeup Artist',    'HSR Layout',  $t->copy()->subYears(5)->subDay(), true],   // edge: 5y + 1 day → highlighted
            // Active, exactly 5 years → NOT highlighted ("more than 5")
            ['Arjun Reddy',      'Nail Technician',  'Whitefield',  $t->copy()->subYears(5), true],          // edge: exactly 5y
            // Active, < 5 years
            ['Sneha Kulkarni',   'Receptionist',     'Indiranagar', $t->copy()->subYears(4)->subMonths(11), true],
            ['Karan Mehta',      'Receptionist',     'HSR Layout',  $t->copy()->subYears(2)->subMonths(4), true],
            ['Pooja Hegde',      'Hair Stylist',     'Koramangala', $t->copy()->subYears(3), true],
            ['Aditya Joshi',     'Spa Therapist',    'Whitefield',  $t->copy()->subYears(1)->subMonths(2), true],
            ['Ishita Banerjee',  'Makeup Artist',    'Indiranagar', $t->copy()->subMonths(7), true],
            ['Nikhil Das',       'Nail Technician',  'Koramangala', $t->copy()->subMonths(2), true],
            ['Lakshmi Pillai',   'Skin Specialist',  'HSR Layout',  $t->copy()->subYears(4)->subMonths(1), true],
            ['Rohan Kapoor',     'Hair Stylist',     'Whitefield',  $t->copy()->subWeeks(3), true],
            // Inactive, > 5 years → NOT highlighted
            ['Suresh Gowda',     'Senior Stylist',   'Indiranagar', $t->copy()->subYears(10), false],
            ['Kavya Srinivasan', 'Spa Therapist',    'Koramangala', $t->copy()->subYears(6)->subMonths(5), false],
            // Inactive, < 5 years
            ['Manish Tiwari',    'Receptionist',     'Whitefield',  $t->copy()->subYears(1)->subMonths(8), false],
            ['Neha Agarwal',     'Nail Technician',  'HSR Layout',  $t->copy()->subYears(3)->subMonths(3), false],
        ];

        foreach ($staff as $i => [$name, $designation, $branch, $joined, $active]) {
            Employee::updateOrCreate(
                ['employee_code' => sprintf('ZY-%04d', $i + 1)],
                [
                    'name' => $name,
                    'email' => strtolower(str_replace(' ', '.', $name)).'@example.com',
                    'phone' => sprintf('+91 98450%05d', 10000 + $i),
                    'designation' => $designation,
                    'branch' => $branch,
                    'joining_date' => $joined->toDateString(),
                    'is_active' => $active,
                ],
            );
        }

        $this->seedGeneratedStaff(count($staff));
    }

    /** FR-19: 40 more staff from a fixed Faker seed, so every run gives the same data. */
    private function seedGeneratedStaff(int $offset): void
    {
        $faker = \Faker\Factory::create('en_IN');
        $faker->seed(2026);
        $today = Carbon::today();

        // Weighted so stylists/therapists dominate, like a real salon chain.
        $roles = [
            'Hair Stylist' => 8, 'Senior Stylist' => 5, 'Spa Therapist' => 6, 'Nail Technician' => 5,
            'Makeup Artist' => 4, 'Skin Specialist' => 3, 'Receptionist' => 5, 'Store Manager' => 2,
        ];
        $rolePool = collect($roles)->flatMap(fn ($w, $r) => array_fill(0, $w, $r))->all();
        $branches = ['Indiranagar', 'Indiranagar', 'Koramangala', 'Koramangala', 'HSR Layout', 'Whitefield', 'JP Nagar'];

        for ($i = 0; $i < 40; $i++) {
            $code = sprintf('ZY-%04d', $offset + $i + 1);
            $name = $faker->firstName().' '.$faker->lastName();
            // Hiring grows over the years: newer years get more joiners.
            $daysAgo = (int) (pow($faker->randomFloat(4, 0, 1), 1.6) * 365 * 11);

            Employee::updateOrCreate(['employee_code' => $code], [
                'name' => $name,
                'email' => strtolower(preg_replace('/[^a-z]+/i', '.', $name)).'.'.($offset + $i + 1).'@example.com',
                'phone' => '+91 9'.$faker->numerify('#########'),
                'designation' => $faker->randomElement($rolePool),
                'branch' => $faker->randomElement($branches),
                'joining_date' => $today->copy()->subDays($daysAgo)->toDateString(),
                'is_active' => $faker->boolean(85),
            ]);
        }
    }
}
