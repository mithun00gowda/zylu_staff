<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/** Partial updates allowed: every field is `sometimes`. */
class UpdateEmployeeRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $id = $this->route('employee')->id;

        return [
            'employee_code' => ['sometimes', 'required', 'string', 'max:20', Rule::unique('employees')->ignore($id)],
            'name' => ['sometimes', 'required', 'string', 'max:255'],
            'email' => ['sometimes', 'required', 'email', 'max:255', Rule::unique('employees')->ignore($id)],
            'phone' => ['sometimes', 'nullable', 'string', 'max:30'],
            'designation' => ['sometimes', 'required', 'string', 'max:100'],
            'branch' => ['sometimes', 'nullable', 'string', 'max:100'],
            'joining_date' => ['sometimes', 'required', 'date', 'before_or_equal:today'],
            'is_active' => ['sometimes', 'boolean'],
        ];
    }
}
