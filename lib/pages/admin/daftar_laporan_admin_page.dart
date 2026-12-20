import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;

import '../../services/auth_service.dart';
import 'detail_laporan_admin_page.dart';

class DaftarLaporanAdminPage extends StatefulWidget {
  const DaftarLaporanAdminPage({super.key});

  @override
  State<DaftarLaporanAdminPage> createState() => _DaftarLaporanAdminPageState();
}

class _DaftarLaporanAdminPageState extends State<DaftarLaporanAdminPage> {
  bool isLoading = true;
  String? errorMessage;

  List<dynamic> daftarLaporan = [];
  String filterStatus = 'Semua';

  @override
  void initState() {
    super.initState();
    ambilDataLaporan();
  }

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

        if (!mounted) return;

        setState(() {
          daftarLaporan = laporan;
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

  List<dynamic> get laporanTerfilter {
    if (filterStatus == 'Semua') {
      return daftarLaporan;
    }

    return daftarLaporan.where((laporan) {
      return laporan['status']?.toString().toLowerCase() ==
          filterStatus.toLowerCase();
    }).toList();
  }

  String teksStatus(String status) {
    switch (status) {
      case 'menunggu':
        return 'Menunggu Verifikasi';
      case 'diverifikasi':
        return 'Terverifikasi';
      case 'ditolak':
        return 'Ditolak';
      case 'selesai':
        return 'Selesai';
      default:
        return status;
    }
  }

  Color warnaStatus(String status) {
    switch (status) {
      case 'menunggu':
        return Colors.orange;
      case 'diverifikasi':
        return Colors.green;
      case 'ditolak':
        return Colors.red;
      case 'selesai':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  void bukaDetailLaporan(dynamic laporan) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DetailLaporanAdminPage(
          laporan: Map<String, dynamic>.from(laporan as Map),
        ),
      ),
    );
  }

  // Mengubah koordinat laporan menjadi angka yang dapat dibaca peta.
  LatLng? koordinatLaporan(dynamic laporan) {
    final latitude = double.tryParse(laporan['latitude']?.toString() ?? '');
    final longitude = double.tryParse(laporan['longitude']?.toString() ?? '');

    if (latitude == null || longitude == null) return null;
    if (latitude < -90 || latitude > 90) return null;
    if (longitude < -180 || longitude > 180) return null;

    return LatLng(latitude, longitude);
  }

  Widget petaLaporan() {
    final laporanDenganKoordinat = laporanTerfilter.where((laporan) {
      return koordinatLaporan(laporan) != null;
    }).toList();

    return Container(
      height: 300,
      margin: const EdgeInsets.only(bottom: 18),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              children: [
                Icon(Icons.map_outlined, color: Color(0xFF0056B3)),
                SizedBox(width: 8),
                Text(
                  'Peta Lokasi Genangan',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          Expanded(
            child: laporanDenganKoordinat.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'Belum ada laporan dengan koordinat lokasi.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  )
                : FlutterMap(
                    options: const MapOptions(
                      initialCenter: LatLng(1.0456, 104.0305),
                      initialZoom: 11,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.genang_lapor',
                      ),
                      MarkerLayer(
                        markers: laporanDenganKoordinat.map((laporan) {
                          final status =
                              laporan['status']?.toString().toLowerCase() ??
                              'menunggu';
                          final warna = warnaStatus(status);
                          final titik = koordinatLaporan(laporan)!;

                          return Marker(
                            point: titik,
                            width: 44,
                            height: 50,
                            child: GestureDetector(
                              onTap: () => bukaDetailLaporan(laporan),
                              child: Icon(
                                Icons.location_on,
                                color: warna,
                                size: 42,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      ExpandableAttributionLayer(
                        expandedBuilder: (context) => const Text(
                          '© OpenStreetMap contributors',
                          style: TextStyle(fontSize: 10),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget itemLaporan(dynamic laporan) {
    final lokasi = laporan['lokasi']?.toString() ?? 'Lokasi tidak tersedia';

    final status = laporan['status']?.toString().toLowerCase() ?? 'menunggu';

    final tingkat = laporan['tingkat_genangan']?.toString() ?? '-';

    final ketinggian = laporan['ketinggian_genangan']?.toString() ?? '-';

    final user = laporan['user'];
    final namaPelapor = user is Map
        ? user['name']?.toString() ?? 'Nama tidak tersedia'
        : 'Nama tidak tersedia';

    final warna = warnaStatus(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => bukaDetailLaporan(laporan),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.location_on,
                      color: Color(0xFF0056B3),
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        lokasi,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: Colors.grey),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.person_outline,
                      size: 17,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        namaPelapor,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    const Icon(Icons.water, size: 17, color: Colors.grey),
                    const SizedBox(width: 6),
                    Text(
                      '$ketinggian cm • $tingkat',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: warna.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    teksStatus(status),
                    style: TextStyle(
                      color: warna,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5FA),
      appBar: AppBar(
        title: const Text(
          'Daftar Laporan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0056B3),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: isLoading ? null : ambilDataLaporan,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: ambilDataLaporan,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Semua Laporan Masyarakat',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            Text(
              'Pantau seluruh laporan genangan yang masuk.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 20),

            const Text(
              'Filter Status',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            DropdownButtonFormField<String>(
              initialValue: filterStatus,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
              ),
              items: const [
                DropdownMenuItem(value: 'Semua', child: Text('Semua Laporan')),
                DropdownMenuItem(
                  value: 'menunggu',
                  child: Text('Menunggu Verifikasi'),
                ),
                DropdownMenuItem(
                  value: 'diverifikasi',
                  child: Text('Terverifikasi'),
                ),
                DropdownMenuItem(value: 'ditolak', child: Text('Ditolak')),
                DropdownMenuItem(value: 'selesai', child: Text('Selesai')),
              ],
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  filterStatus = value;
                });
              },
            ),

            const SizedBox(height: 18),

            if (isLoading)
              const Padding(
                padding: EdgeInsets.all(35),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (errorMessage != null)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 40,
                    ),
                    const SizedBox(height: 10),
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
            else if (laporanTerfilter.isEmpty)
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
                      'Tidak ada laporan untuk status ini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              )
            else ...[
              Text(
                '${laporanTerfilter.length} laporan ditemukan',
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              petaLaporan(),
              ...laporanTerfilter.map(itemLaporan),
            ],
          ],
        ),
      ),
    );
  }
}
