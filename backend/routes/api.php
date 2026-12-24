
<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\LaporanController;

// ==========================================
// AUTENTIKASI PUBLIK (TANPA TOKEN)
// ==========================================

Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);

// Verifikasi email OTP
Route::post('/verify-email-otp', [AuthController::class, 'verifyEmailOtp']);
Route::post('/resend-email-otp', [AuthController::class, 'resendEmailOtp']);


// ==========================================
// ENDPOINT YANG MEMERLUKAN TOKEN SANCTUM
// ==========================================

Route::middleware('auth:sanctum')->group(function () {

    // Autentikasi pengguna
    Route::get('/user', [AuthController::class, 'me']);
    Route::post('/logout', [AuthController::class, 'logout']);

    // Pengelolaan profil
    Route::put('/profile', [AuthController::class, 'updateProfile']);

    // Laporan publik
    Route::get('/laporan-publik', [LaporanController::class, 'laporanPublik']);

    // Pengelolaan laporan
    Route::apiResource('laporan', LaporanController::class);

});
