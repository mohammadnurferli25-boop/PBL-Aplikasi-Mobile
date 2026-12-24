<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Mail\EmailVerificationOtpMail;
use App\Models\User;
use App\Models\EmailVerificationOtp;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Illuminate\Validation\ValidationException;
use Throwable;

class AuthController extends Controller
{
    /**
     * Membuat dan mengirim OTP ke email pengguna.
     */
    private function kirimOtp(User $user): void
    {
        $otp = (string) random_int(100000, 999999);

        EmailVerificationOtp::updateOrCreate(
            ['user_id' => $user->id],
            [
                'otp_hash' => Hash::make($otp),
                'expires_at' => now()->addMinutes(5),
                'attempts' => 0,
                'last_sent_at' => now(),
            ]
        );

        Mail::to($user->email)->send(
            new EmailVerificationOtpMail($otp, $user->name)
        );
    }

    /**
     * Registrasi akun masyarakat.
     */
    public function register(Request $request)
    {
        $validated = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email', 'max:255', 'unique:users,email'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
        ]);

        $user = User::create([
            'name' => $validated['name'],
            'email' => $validated['email'],
            'password' => $validated['password'],
            'role' => 'masyarakat',
            'status_akun' => 'aktif',
        ]);

        try {
            $this->kirimOtp($user);
        } catch (Throwable $e) {
            return response()->json([
                'message' => 'Akun berhasil dibuat, tetapi email OTP gagal dikirim. Silakan minta kirim ulang kode.',
            ], 500);
        }

        return response()->json([
            'message' => 'Registrasi berhasil. Silakan periksa email untuk mendapatkan kode OTP.',
            'email' => $user->email,
        ], 201);
    }

    /**
     * Mengirim ulang OTP untuk akun yang belum terverifikasi.
     */
    public function resendEmailOtp(Request $request)
    {
        $validated = $request->validate([
            'email' => ['required', 'email'],
        ]);

        $user = User::where('email', $validated['email'])->first();

        if (! $user || $user->email_verified_at !== null) {
            return response()->json([
                'message' => 'Jika akun tersedia dan belum terverifikasi, kode OTP akan dikirim.',
            ]);
        }

        $otpRecord = EmailVerificationOtp::where('user_id', $user->id)->first();

        if (
            $otpRecord &&
            $otpRecord->last_sent_at &&
            $otpRecord->last_sent_at->diffInSeconds(now()) < 60
        ) {
            return response()->json([
                'message' => 'Tunggu 60 detik sebelum meminta kode OTP kembali.',
            ], 429);
        }

        try {
            $this->kirimOtp($user);
        } catch (Throwable $e) {
            \Log::error('Gagal mengirim OTP email admin', [
                'email' => $user->email,
                'error' => $e->getMessage(),
                'file' => $e->getFile(),
                'line' => $e->getLine(),
            ]);

            return response()->json([
                'message' => 'Email OTP gagal dikirim.',
                'debug' => config('app.debug') ? $e->getMessage() : null,
            ], 500);
        }

        return response()->json([
            'message' => 'Jika akun tersedia dan belum terverifikasi, kode OTP akan dikirim.',
        ]);
    }

    /**
     * Memverifikasi kode OTP.
     */
    public function verifyEmailOtp(Request $request)
    {
        $validated = $request->validate([
            'email' => ['required', 'email'],
            'otp' => ['required', 'digits:6'],
        ]);

        $user = User::where('email', $validated['email'])->first();

        if (! $user) {
            return response()->json([
                'message' => 'Email atau kode OTP tidak valid.',
            ], 422);
        }

        if ($user->email_verified_at !== null) {
            return response()->json([
                'message' => 'Email sudah terverifikasi.',
            ]);
        }

        $otpRecord = EmailVerificationOtp::where('user_id', $user->id)->first();

        if (! $otpRecord) {
            return response()->json([
                'message' => 'Kode OTP tidak ditemukan. Silakan minta kode baru.',
            ], 422);
        }

        if ($otpRecord->expires_at->isPast()) {
            $otpRecord->delete();

            return response()->json([
                'message' => 'Kode OTP sudah kedaluwarsa. Silakan minta kode baru.',
            ], 422);
        }

        if ($otpRecord->attempts >= 5) {
            return response()->json([
                'message' => 'Batas percobaan OTP telah habis. Silakan minta kode baru.',
            ], 429);
        }

        if (! Hash::check($validated['otp'], $otpRecord->otp_hash)) {
            $otpRecord->increment('attempts');

            return response()->json([
                'message' => 'Kode OTP salah.',
                'sisa_percobaan' => max(0, 5 - $otpRecord->fresh()->attempts),
            ], 422);
        }

        $user->email_verified_at = now();
        $user->save();

        // OTP dihapus agar tidak dapat digunakan kembali.
        $otpRecord->delete();

        return response()->json([
            'message' => 'Email berhasil diverifikasi. Silakan login.',
        ]);
    }

    /**
     * Login pengguna dan admin.
     */
    public function login(Request $request)
    {
        $credentials = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);

        $user = User::where('email', $credentials['email'])->first();

        if (! $user || ! Hash::check($credentials['password'], $user->password)) {
            throw ValidationException::withMessages([
                'email' => ['Email atau password salah.'],
            ]);
        }

        if ($user->status_akun !== 'aktif') {
            return response()->json([
                'message' => 'Akun kamu tidak aktif atau telah diblokir.',
            ], 403);
        }

        if ($user->email_verified_at === null) {
            return response()->json([
                'code' => 'email_not_verified',
                'message' => 'Email belum diverifikasi. Silakan verifikasi email terlebih dahulu.',
                'email' => $user->email,
            ], 403);
        }

        $token = $user->createToken('genanglapor-mobile')->plainTextToken;

        return response()->json([
            'message' => 'Login berhasil.',
            'user' => $user,
            'token' => $token,
        ]);
    }

    public function me(Request $request)
    {
        return response()->json([
            'user' => $request->user(),
        ]);
    }

    public function updateProfile(Request $request)
    {
        $user = $request->user();

        $validated = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email', 'max:255', 'unique:users,email,' . $user->id],
            'current_password' => ['nullable', 'required_with:new_password', 'string'],
            'new_password' => ['nullable', 'required_with:current_password', 'string', 'min:8', 'confirmed'],
        ]);

        if (! empty($validated['new_password'])) {
            if (
                empty($validated['current_password']) ||
                ! Hash::check($validated['current_password'], $user->password)
            ) {
                throw ValidationException::withMessages([
                    'current_password' => ['Password lama tidak sesuai.'],
                ]);
            }

            $user->password = $validated['new_password'];
        }

        $emailBerubah = $user->email !== $validated['email'];

        $user->name = $validated['name'];
        $user->email = $validated['email'];

        if ($emailBerubah) {
            $user->email_verified_at = null;
        }

        $user->save();

        if ($emailBerubah) {
            try {
                $this->kirimOtp($user);
            } catch (Throwable $e) {
                return response()->json([
                    'message' => 'Profil diperbarui, tetapi OTP gagal dikirim. Silakan minta kirim ulang kode.',
                    'user' => $user,
                ], 500);
            }
        }

        return response()->json([
            'message' => $emailBerubah
                ? 'Profil diperbarui. Silakan verifikasi email baru.'
                : 'Profil berhasil diperbarui.',
            'user' => $user,
        ]);
    }

    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json([
            'message' => 'Logout berhasil.',
        ]);
    }
}
