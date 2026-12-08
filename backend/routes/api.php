<?php

use App\Http\Controllers\Api\DashboardController;
use App\Http\Controllers\Api\EmployeeController;
use App\Http\Controllers\Api\LookupController;
use Illuminate\Support\Facades\Route;

Route::get('dashboard', DashboardController::class);   // FR-14
Route::get('lookups', LookupController::class);        // FR-16
Route::apiResource('employees', EmployeeController::class); // FR-1–3, FR-5
