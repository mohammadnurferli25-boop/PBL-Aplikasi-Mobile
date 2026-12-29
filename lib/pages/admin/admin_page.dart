import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../services/auth_service.dart';
import 'profil_admin_page.dart';
import 'daftar_laporan_admin_page.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  bool isLoading = true;
  String? errorMessage;

  List<dynamic> daftarLaporan = [];

  int totalLaporan = 0;
  int menunggu = 0;
  int diverifikasi = 0;
  int ditolak = 0;
  int selesai = 0;

  @override
  void initState() {
    super.initState();
    ambilDataLaporan();
  }

  // Mengambil seluruh laporan dari Laravel API.
  Future<void> ambilDataLaporan() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final token = await AuthService().getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token login tidak ditemukan. Silakan login kembali.');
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
        final data = jsonDecode(response.body);

        final List<dynamic> laporan = List<dynamic>.from(data['data'] ?? []);

        int jumlahMenunggu = 0;
        int jumlahDiverifikasi = 0;
        int jumlahDitolak = 0;
        int jumlahSelesai = 0;

        for (final item in laporan) {
          final status = item['status']?.toString().toLowerCase();

          if (status == 'menunggu') {
            jumlahMenunggu++;
          } else if (status == 'diverifikasi') {
            jumlahDiverifikasi++;
          } else if (status == 'ditolak') {
            jumlahDitolak++;
          } else if (status == 'selesai') {
            jumlahSelesai++;
          }
        }

        if (!mounted) return;

        setState(() {
          daftarLaporan = laporan;
          totalLaporan = laporan.length;
          menunggu = jumlahMenunggu;
          diverifikasi = jumlahDiverifikasi;
          ditolak = jumlahDitolak;
          selesai = jumlahSelesai;
          isLoading = false;
        });
      } else if (response.statusCode == 401) {
        throw Exception('Sesi login berakhir. Silakan login kembali.');
      } else if (response.statusCode == 403) {
        throw Exception('Kamu tidak memiliki akses sebagai Admin.');
      } else {
        throw Exception(
          'Gagal mengambil laporan. Kode: ${response.statusCode}',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString().replaceFirst('Exception: ', '');
        isLoading = false;
      });
    }
  }

  // Kartu ringkasan dashboard.
  Widget kartuStatistik({
    required String judul,
    required int jumlah,
    required IconData ikon,
    required Color warna,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, color: warna, size: 28),
          const SizedBox(height: 12),
          Text(
            jumlah.toString(),
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: warna,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            judul,
            style: const TextStyle(fontSize: 12, color: Colors.black87),
          ),
        ],
      ),
    );
  }

  // Menampilkan laporan terbaru.
  Widget itemLaporan(dynamic laporan) {
    final lokasi = laporan['lokasi']?.toString() ?? 'Lokasi tidak tersedia';
    final status = laporan['status']?.toString() ?? 'menunggu';
    final tingkat = laporan['tingkat_genangan']?.toString() ?? '-';

    Color warnaStatus = Colors.orange;
    String teksStatus = 'Menunggu';

    if (status == 'diverifikasi') {
      warnaStatus = Colors.green;
      teksStatus = 'Terverifikasi';
    } else if (status == 'ditolak') {
      warnaStatus = Colors.red;
      teksStatus = 'Ditolak';
    } else if (status == 'selesai') {
      warnaStatus = Colors.blue;
      teksStatus = 'Selesai';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.location_on, color: Color(0xFF0056B3)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lokasi,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Tingkat genangan: $tingkat',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Text(
                  teksStatus,
                  style: TextStyle(
                    color: warnaStatus,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5FA),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          'Dashboard Admin',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0056B3),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ProfilAdminPage(),
                ),
              );
            },
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'Profil Admin',
          ),
          IconButton(
            onPressed: isLoading ? null : ambilDataLaporan,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh data',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: ambilDataLaporan,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Selamat Datang, Admin!',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Pantau dan kelola laporan genangan masyarakat.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 22),

            const Text(
              'Ringkasan Laporan',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            if (isLoading)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (errorMessage != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 35,
                    ),
                    const SizedBox(height: 8),
                    Text(errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: ambilDataLaporan,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              )
            else ...[
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.35,
                children: [
                  kartuStatistik(
                    judul: 'Total Laporan',
                    jumlah: totalLaporan,
                    ikon: Icons.description,
                    warna: Colors.blue,
                  ),
                  kartuStatistik(
                    judul: 'Menunggu Verifikasi',
                    jumlah: menunggu,
                    ikon: Icons.access_time,
                    warna: Colors.orange,
                  ),
                  kartuStatistik(
                    judul: 'Terverifikasi',
                    jumlah: diverifikasi,
                    ikon: Icons.check_circle,
                    warna: Colors.green,
                  ),
                  kartuStatistik(
                    judul: 'Ditolak',
                    jumlah: ditolak,
                    ikon: Icons.cancel,
                    warna: Colors.red,
                  ),
                  kartuStatistik(
                    judul: 'Selesai',
                    jumlah: selesai,
                    ikon: Icons.task_alt,
                    warna: Colors.teal,
                  ),
                ],
              ),
              const SizedBox(height: 24),

              const Text(
                'Laporan Terbaru',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const DaftarLaporanAdminPage(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.list_alt),
                  label: const Text('Lihat Semua Laporan'),
                ),
              ),

              if (daftarLaporan.isEmpty)
                Container(
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Column(
                    children: [
                      Icon(Icons.inbox_outlined, size: 45, color: Colors.grey),
                      SizedBox(height: 10),
                      Text(
                        'Belum ada laporan masyarakat.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                )
              else
                ...daftarLaporan.take(5).map(itemLaporan),
            ],
          ],
        ),
      ),
    );
  }
}
