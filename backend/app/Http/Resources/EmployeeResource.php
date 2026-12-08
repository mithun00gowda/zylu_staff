<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** SPEC §6: API shape for one employee, including server-computed fields (BR-3). */
class EmployeeResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'employee_code' => $this->employee_code,
            'name' => $this->name,
            'email' => $this->email,
            'phone' => $this->phone,
            'designation' => $this->designation,
            'branch' => $this->branch,
            'joining_date' => $this->joining_date->toDateString(),
            'is_active' => $this->is_active,
            'years_of_service' => $this->years_of_service,
            'is_highlighted' => $this->is_highlighted,
        ];
    }
}
