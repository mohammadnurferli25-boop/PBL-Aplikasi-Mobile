<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Laporan;
use Illuminate\Http\Request;

class LaporanController extends Controller
{
    // Menentukan kategori berdasarkan ketinggian genangan
    private function tentukanKategori(int $ketinggian): string
    {
        if ($ketinggian <= 30) {
            return 'Rendah';
        } elseif ($ketinggian <= 60) {
            return 'Sedang';
        }

        return 'Tinggi';
    }

    // Menampilkan laporan sesuai role pengguna
    public function index(Request $request)
    {
        $user = $request->user();

        if ($user->role === 'admin') {
            $laporans = Laporan::with('user:id,name,email')
                ->latest()
                ->get();
        } else {
            $laporans = Laporan::with('user:id,name,email')
                ->where('user_id', $user->id)
                ->latest()
                ->get();
        }

        return response()->json([
            'success' => true,
            'message' => 'Data laporan berhasil diambil.',
            'data' => $laporans,
        ]);
    }

    // Menampilkan laporan publik yang sudah diproses admin
    public function laporanPublik()
    {
        $laporans = Laporan::select([
                'id',
                'user_id',
                'lokasi',
                'latitude',
                'longitude',
                'tingkat_genangan',
                'ketinggian_genangan',
                'deskripsi',
                'foto',
                'status',
                'alasan_penolakan', // Ditambahkan
                'created_at',
                'updated_at',
            ])
            ->with('user:id,name')
            ->whereIn('status', [
                'diverifikasi',
                'ditolak',
                'selesai',
            ])
            ->latest()
            ->get();

        return response()->json([
            'success' => true,
            'message' => 'Laporan publik berhasil diambil.',
            'data' => $laporans,
        ]);
    }

    // Membuat laporan baru
    public function store(Request $request)
    {
        $validated = $request->validate([
            'lokasi' => 'required|string|max:255',
            'latitude' => 'required|numeric|between:-90,90',
            'longitude' => 'required|numeric|between:-180,180',
            'ketinggian_genangan' => 'required|integer|min:0',
            'deskripsi' => 'nullable|string|max:2000',
            'foto' => 'nullable|image|mimes:jpg,jpeg,png,webp|max:5120',
        ]);

        // Menentukan kategori secara otomatis
        $validated['tingkat_genangan'] = $this->tentukanKategori(
            $validated['ketinggian_genangan']
        );

        if ($request->hasFile('foto')) {
            $validated['foto'] = $request->file('foto')
                ->store('laporan', 'public');
        }

        $validated['user_id'] = $request->user()->id;
        $validated['status'] = 'menunggu';
        $validated['alasan_penolakan'] = null;

        $laporan = Laporan::create($validated);

        return response()->json([
            'success' => true,
            'message' => 'Laporan berhasil disimpan.',
            'data' => $laporan,
        ], 201);
    }

    // Melihat detail laporan
    public function show(Request $request, Laporan $laporan)
    {
        $user = $request->user();

        abort_unless(
            $user->role === 'admin' || $laporan->user_id === $user->id,
            403,
            'Kamu tidak memiliki akses ke laporan ini.'
        );

        $laporan->load('user:id,name,email');

        return response()->json([
            'success' => true,
            'data' => $laporan,
        ]);
    }


    // Memperbarui laporan: khusus admin
    public function update(Request $request, Laporan $laporan)
    {
        abort_unless(
            $request->user()->role === 'admin',
            403,
            'Hanya admin yang dapat memperbarui laporan.'
        );

        $validated = $request->validate([
            'lokasi' => 'sometimes|required|string|max:255',
            'latitude' => 'sometimes|required|numeric|between:-90,90',
            'longitude' => 'sometimes|required|numeric|between:-180,180',
            'ketinggian_genangan' => 'sometimes|required|integer|min:0',
            'deskripsi' => 'nullable|string|max:2000',
            'foto' => 'nullable|string|max:255',
            'status' => 'sometimes|required|in:menunggu,diverifikasi,ditolak,selesai',

            'alasan_penolakan' => 'required_if:status,ditolak|nullable|string|max:1000',
        ]);

        // Jika status ditolak, pastikan alasan tidak kosong.
        if (
            isset($validated['status']) &&
            $validated['status'] === 'ditolak'
        ) {
            $alasan = trim($validated['alasan_penolakan'] ?? '');

            if ($alasan === '') {
                return response()->json([
                    'success' => false,
                    'message' => 'Alasan penolakan wajib diisi.',
                    'errors' => [
                        'alasan_penolakan' => [
                            'Alasan penolakan wajib diisi.'
                        ]
                    ]
                ], 422);
            }

            $validated['alasan_penolakan'] = $alasan;
        }

        // Jika status berubah selain ditolak, hapus alasan lama.
        elseif (isset($validated['status'])) {
            $validated['alasan_penolakan'] = null;
        }

        // Simpan perubahan ke database.
        $laporan->update($validated);

        // Ambil kembali data terbaru.
        $laporan->refresh();

        return response()->json([
            'success' => true,
            'message' => 'Laporan berhasil diperbarui.',
            'data' => $laporan->load('user:id,name,email'),
        ], 200);
    }


    // Menghapus laporan: khusus admin
    public function destroy(Request $request, Laporan $laporan)
    {
        abort_unless(
            $request->user()->role === 'admin',
            403,
            'Hanya admin yang dapat menghapus laporan.'
        );

        $laporan->delete();

        return response()->json([
            'success' => true,
            'message' => 'Laporan berhasil dihapus.',
        ]);
    }
}
