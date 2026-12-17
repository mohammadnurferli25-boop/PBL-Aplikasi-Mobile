import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../services/auth_service.dart';

class DaftarLaporanPage extends StatefulWidget {
  const DaftarLaporanPage({super.key});

  @override
  State<DaftarLaporanPage> createState() => _DaftarLaporanPageState();
}

class _DaftarLaporanPageState extends State<DaftarLaporanPage> {
  List<Map<String, dynamic>> daftarLaporan = [];

  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    ambilLaporan();
  }

  // ==========================================================
  // MENGAMBIL DATA LAPORAN DARI LARAVEL
  // ==========================================================

  Future<void> ambilLaporan() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final authService = AuthService();
      final token = await authService.getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Sesi login tidak ditemukan. Silakan login kembali.');
      }

      final response = await http
          .get(
            Uri.parse('$baseUrl/laporan'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final hasil = jsonDecode(response.body);

        if (hasil is Map && hasil['data'] is List) {
          if (!mounted) return;

          setState(() {
            daftarLaporan = List<Map<String, dynamic>>.from(hasil['data']);
            isLoading = false;
          });
        } else {
          throw Exception('Format data laporan tidak sesuai.');
        }
      } else if (response.statusCode == 401) {
        throw Exception('Sesi login telah berakhir. Silakan login kembali.');
      } else {
        throw Exception(
          'Gagal mengambil laporan. Kode: ${response.statusCode}',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  // ==========================================================
  // ALAMAT FOTO
  // ==========================================================

  String? alamatFoto(dynamic foto) {
    if (foto == null || foto.toString().isEmpty) {
      return null;
    }

    final path = foto.toString();

    if (path.startsWith('http')) {
      return path;
    }

    final cleanPath = path.startsWith('/') ? path.substring(1) : path;

    return '${baseUrl.replaceFirst('/api', '')}/storage/$cleanPath';
  }

  // ==========================================================
  // TAMPILAN STATUS LAPORAN
  // ==========================================================

  Color warnaStatus(String status) {
    switch (status.toLowerCase()) {
      case 'menunggu':
        return Colors.orange;

      case 'diverifikasi':
        return Colors.blue;

      case 'ditolak':
        return Colors.red;

      case 'selesai':
        return Colors.green;

      default:
        return Colors.grey;
    }
  }

  String namaStatus(String status) {
    switch (status.toLowerCase()) {
      case 'menunggu':
        return 'Menunggu Verifikasi';

      case 'diverifikasi':
        return 'Diverifikasi';

      case 'ditolak':
        return 'Ditolak';

      case 'selesai':
        return 'Selesai';

      default:
        return status;
    }
  }

  // ==========================================================
  // TAMPILAN ALASAN PENOLAKAN
  // ==========================================================

  Widget tampilanAlasanPenolakan(Map<String, dynamic> laporan) {
    final alasan = laporan['alasan_penolakan']?.toString().trim();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: Colors.red.shade700),
              const SizedBox(width: 8),
              Text(
                'Alasan Penolakan',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Colors.red.shade700,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Text(
            alasan != null && alasan.isNotEmpty
                ? alasan
                : 'Alasan penolakan belum tersedia.',
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black87,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // TAMPILAN KARTU LAPORAN
  // ==========================================================

  Widget kartuLaporan(Map<String, dynamic> laporan) {
    final foto = alamatFoto(laporan['foto']);

    final status = laporan['status']?.toString() ?? 'menunggu';

    final warna = warnaStatus(status);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // FOTO LAPORAN
          if (foto != null)
            Image.network(
              foto,
              width: double.infinity,
              height: 190,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 150,
                  color: Colors.grey.shade100,
                  alignment: Alignment.center,
                  child: const Text('Foto tidak dapat dimuat'),
                );
              },
            )
          else
            Container(
              height: 120,
              width: double.infinity,
              color: Colors.grey.shade100,
              alignment: Alignment.center,
              child: const Icon(
                Icons.water_drop_outlined,
                size: 45,
                color: Colors.grey,
              ),
            ),

          // INFORMASI LAPORAN
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Laporan #${laporan['id'] ?? '-'}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                Text('Lokasi: ${laporan['lokasi'] ?? '-'}'),

                const SizedBox(height: 6),

                Text('Latitude: ${laporan['latitude'] ?? '-'}'),

                Text('Longitude: ${laporan['longitude'] ?? '-'}'),

                const SizedBox(height: 8),

                Text(
                  'Tingkat Genangan: '
                  '${laporan['tingkat_genangan'] ?? '-'}',
                ),

                const SizedBox(height: 8),

                Text(
                  'Ketinggian Genangan: '
                  '${laporan['ketinggian_genangan'] ?? '-'} cm',
                ),

                const SizedBox(height: 8),

                Text('Deskripsi: ${laporan['deskripsi'] ?? '-'}'),

                const SizedBox(height: 14),

                // STATUS LAPORAN
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: warna.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Status: ${namaStatus(status)}',
                    style: TextStyle(color: warna, fontWeight: FontWeight.bold),
                  ),
                ),

                // ALASAN PENOLAKAN
                if (status.toLowerCase() == 'ditolak') ...[
                  const SizedBox(height: 14),

                  tampilanAlasanPenolakan(laporan),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Laporan Saya',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: isLoading ? null : ambilLaporan,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 55, color: Colors.grey),

                    const SizedBox(height: 12),

                    const Text(
                      'Gagal mengambil data laporan',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(errorMessage!, textAlign: TextAlign.center),

                    const SizedBox(height: 15),

                    ElevatedButton.icon(
                      onPressed: ambilLaporan,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : daftarLaporan.isEmpty
          ? RefreshIndicator(
              onRefresh: ambilLaporan,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 150),

                  Icon(Icons.inbox_outlined, size: 65, color: Colors.grey),

                  SizedBox(height: 12),

                  Center(child: Text('Belum ada laporan genangan.')),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: ambilLaporan,
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: daftarLaporan.length,
                itemBuilder: (context, index) {
                  final laporan = daftarLaporan[index];

                  return kartuLaporan(laporan);
                },
              ),
            ),
    );
  }
}
