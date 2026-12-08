<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreEmployeeRequest;
use App\Http\Requests\UpdateEmployeeRequest;
use App\Http\Resources\EmployeeResource;
use App\Models\Employee;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;

class EmployeeController extends Controller
{
    /**
     * FR-1 / FR-2 / FR-16: list all employees (default sort: name) with optional filters and sort.
     * `meta` always counts the whole directory, so summary chips don't change when a filter is applied.
     */
    public function index(Request $request): AnonymousResourceCollection
    {
        $request->validate([
            'status' => ['nullable', 'in:active,inactive'],
            'highlighted' => ['nullable', 'boolean'],
            'search' => ['nullable', 'string', 'max:100'],
            'branch' => ['nullable', 'string', 'max:100'],
            'designation' => ['nullable', 'string', 'max:100'],
            'sort' => ['nullable', 'in:'.implode(',', Employee::SORTS)],
        ]);

        $employees = Employee::query()
            ->when($request->query('status') === 'active', fn ($q) => $q->where('is_active', true))
            ->when($request->query('status') === 'inactive', fn ($q) => $q->where('is_active', false))
            ->when($request->boolean('highlighted'), fn ($q) => $q->highlighted())
            ->when($request->filled('branch'), fn ($q) => $q->where('branch', $request->query('branch')))
            ->when($request->filled('designation'), fn ($q) => $q->where('designation', $request->query('designation')))
            ->search($request->query('search'))
            ->sorted($request->query('sort'))
            ->get();

        $active = Employee::where('is_active', true)->count();
        $total = Employee::count();

        return EmployeeResource::collection($employees)->additional([
            'meta' => [
                'total' => $total,
                'active' => $active,
                'inactive' => $total - $active,
                'highlighted' => Employee::highlighted()->count(),
            ],
        ]);
    }

    /** FR-3 (missing id → 404 JSON via route model binding). */
    public function show(Employee $employee): EmployeeResource
    {
        return new EmployeeResource($employee);
    }

    /** FR-5 (stretch). */
    public function store(StoreEmployeeRequest $request): \Illuminate\Http\JsonResponse
    {
        $employee = Employee::create($request->validated());

        return (new EmployeeResource($employee))->response()->setStatusCode(Response::HTTP_CREATED);
    }

    public function update(UpdateEmployeeRequest $request, Employee $employee): EmployeeResource
    {
        $employee->update($request->validated());

        return new EmployeeResource($employee);
    }

    public function destroy(Employee $employee): Response
    {
        $employee->delete();

        return response()->noContent();
    }
}
