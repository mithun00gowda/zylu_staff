<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Employee;
use Illuminate\Http\JsonResponse;

/** FR-16: options for filter dropdowns and the employee form. */
class LookupController extends Controller
{
    public function __invoke(): JsonResponse
    {
        $merge = fn (array $defaults, string $column) => collect($defaults)
            ->merge(Employee::query()->whereNotNull($column)->distinct()->pluck($column))
            ->unique()->sort()->values();

        return response()->json([
            'data' => [
                'branches' => $merge(Employee::BRANCHES, 'branch'),
                'designations' => $merge(Employee::DESIGNATIONS, 'designation'),
            ],
        ]);
    }
}
