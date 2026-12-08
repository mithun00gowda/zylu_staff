<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class StoreEmployeeRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true; // No auth in this exercise.
    }

    public function rules(): array
    {
        return [
            'employee_code' => ['required', 'string', 'max:20', 'unique:employees,employee_code'],
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email', 'max:255', 'unique:employees,email'],
            'phone' => ['nullable', 'string', 'max:30'],
            'designation' => ['required', 'string', 'max:100'],
            'branch' => ['nullable', 'string', 'max:100'],
            'joining_date' => ['required', 'date', 'before_or_equal:today'],
            'is_active' => ['sometimes', 'boolean'],
        ];
    }
}
