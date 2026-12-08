<?php

namespace Database\Factories;

use App\Models\Employee;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Carbon;

/** @extends Factory<Employee> */
class EmployeeFactory extends Factory
{
    private const DESIGNATIONS = [
        'Senior Stylist', 'Hair Stylist', 'Spa Therapist', 'Nail Technician',
        'Makeup Artist', 'Receptionist', 'Store Manager', 'Skin Specialist',
    ];

    private const BRANCHES = ['Indiranagar', 'Koramangala', 'HSR Layout', 'Whitefield'];

    public function definition(): array
    {
        return [
            'employee_code' => 'ZY-'.$this->faker->unique()->numerify('####'),
            'name' => $this->faker->name(),
            'email' => $this->faker->unique()->safeEmail(),
            'phone' => $this->faker->numerify('+91 98#######'),
            'designation' => $this->faker->randomElement(self::DESIGNATIONS),
            'branch' => $this->faker->randomElement(self::BRANCHES),
            'joining_date' => $this->faker->dateTimeBetween('-12 years', 'now')->format('Y-m-d'),
            'is_active' => true,
        ];
    }

    public function inactive(): static
    {
        return $this->state(['is_active' => false]);
    }

    public function joined(Carbon $date): static
    {
        return $this->state(['joining_date' => $date->toDateString()]);
    }
}
