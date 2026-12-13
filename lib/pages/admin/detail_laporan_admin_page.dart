import 'package:flutter/material.dart';

import '../../services/auth_service.dart';

class DetailLaporanAdminPage extends StatelessWidget {
  final Map<String, dynamic> laporan;

  const DetailLaporanAdminPage({super.key, required this.laporan});

  static const Color warnaUtama = Color(0xFF0056B3);
  static const Color warnaLatar = Color(0xFFF2F5FA);

  // Mengambil informasi pelapor.
  String get namaPelapor {
    final user = laporan['user'];

    if (user is Map) {
      return user['name']?.toString() ?? 'Nama tidak tersedia';
    }

    return 'Nama tidak tersedia';
  }

  String get emailPelapor {
    final user = laporan['user'];

    if (user is Map) {
      return user['email']?.toString() ?? 'Email tidak tersedia';
    }

    return 'Email tidak tersedia';
  }

  // Mengubah status menjadi teks yang mudah dibaca.
  String get teksStatus {
    switch (laporan['status']?.toString().toLowerCase()) {
      case 'menunggu':
        return 'Menunggu Verifikasi';
      case 'diverifikasi':
        return 'Terverifikasi';
      case 'ditolak':
        return 'Ditolak';
      case 'selesai':
        return 'Selesai';
      default:
        return 'Status tidak diketahui';
    }
  }

  // Menentukan warna berdasarkan status.
  Color get warnaStatus {
    switch (laporan['status']?.toString().toLowerCase()) {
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

  // Mengubah tanggal dari API menjadi format Indonesia.
  String get tanggalLaporan {
    final tanggal = laporan['created_at']?.toString();

    if (tanggal == null || tanggal.isEmpty) {
      return 'Tanggal tidak tersedia';
    }

    final parsed = DateTime.tryParse(tanggal);

    if (parsed == null) {
      return 'Tanggal tidak valid';
    }

    final waktu = parsed.toLocal();

    final hari = waktu.day.toString().padLeft(2, '0');
    final bulan = waktu.month.toString().padLeft(2, '0');
    final tahun = waktu.year;
    final jam = waktu.hour.toString().padLeft(2, '0');
    final menit = waktu.minute.toString().padLeft(2, '0');

    return '$hari/$bulan/$tahun • $jam:$menit';
  }

  // Menentukan URL foto dari Laravel Storage.
  String? get fotoUrl {
    final foto = laporan['foto']?.toString().trim();

    if (foto == null || foto.isEmpty) {
      return null;
    }

    final uri = Uri.tryParse(foto);

    // Jika API memberikan URL lengkap.
    if (uri != null &&
        uri.hasScheme &&
        (uri.scheme == 'http' || uri.scheme == 'https')) {
      return foto;
    }

    final rootUrl = baseUrl.replaceFirst(RegExp(r'/api/?$'), '');

    final path = foto.replaceFirst(RegExp(r'^/+'), '');

    if (path.startsWith('storage/')) {
      return '$rootUrl/$path';
    }

    return '$rootUrl/storage/$path';
  }

  // Widget untuk menampilkan judul bagian.
  Widget judulBagian(String judul, IconData ikon) {
    return Row(
      children: [
        Icon(ikon, color: warnaUtama, size: 21),
        const SizedBox(width: 9),
        Text(
          judul,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  // Widget informasi dengan label dan nilai.
  Widget itemInformasi(String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.only(top: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 4),
          Text(
            nilai,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  // Widget kartu informasi.
  Widget kartuInformasi({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: child,
    );
  }

  // Menampilkan foto laporan.
  Widget tampilanFoto() {
    final url = fotoUrl;

    if (url == null) {
      return Container(
        height: 210,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_not_supported_outlined,
              size: 55,
              color: Colors.grey,
            ),
            SizedBox(height: 10),
            Text(
              'Foto laporan belum tersedia',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        url,
        width: double.infinity,
        height: 230,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;

          return const SizedBox(
            height: 230,
            child: Center(child: CircularProgressIndicator()),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return Container(
            height: 210,
            color: Colors.grey.shade100,
            child: const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.broken_image_outlined,
                    size: 50,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Foto gagal dimuat',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lokasi = laporan['lokasi']?.toString() ?? 'Lokasi tidak tersedia';

    final latitude = laporan['latitude']?.toString() ?? '-';

    final longitude = laporan['longitude']?.toString() ?? '-';

    final tingkat = laporan['tingkat_genangan']?.toString() ?? '-';

    final ketinggian = laporan['ketinggian_genangan']?.toString();

    final deskripsi = laporan['deskripsi']?.toString() ?? 'Tidak ada deskripsi';

    final id = laporan['id']?.toString() ?? '-';

    return Scaffold(
      backgroundColor: warnaLatar,
      appBar: AppBar(
        title: const Text(
          'Detail Laporan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: warnaUtama,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Identitas laporan dan status.
            kartuInformasi(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Laporan #$id',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: warnaStatus.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      teksStatus,
                      style: TextStyle(
                        color: warnaStatus,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Dikirim: $tanggalLaporan',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Foto laporan.
            kartuInformasi(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  judulBagian('Foto Genangan', Icons.image_outlined),
                  const SizedBox(height: 15),
                  tampilanFoto(),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Informasi pelapor.
            kartuInformasi(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  judulBagian('Informasi Pelapor', Icons.person_outline),
                  itemInformasi('Nama Pelapor', namaPelapor),
                  itemInformasi('Email', emailPelapor),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Informasi lokasi.
            kartuInformasi(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  judulBagian('Informasi Lokasi', Icons.location_on_outlined),
                  itemInformasi('Alamat Lokasi', lokasi),
                  itemInformasi('Latitude', latitude),
                  itemInformasi('Longitude', longitude),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Informasi genangan.
            kartuInformasi(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  judulBagian('Informasi Genangan', Icons.water_outlined),
                  itemInformasi(
                    'Ketinggian Genangan',
                    ketinggian == null || ketinggian == 'null'
                        ? 'Tidak tersedia'
                        : '$ketinggian cm',
                  ),
                  itemInformasi('Kategori Genangan', tingkat),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Deskripsi laporan.
            kartuInformasi(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  judulBagian('Deskripsi Laporan', Icons.description_outlined),
                  const SizedBox(height: 13),
                  Text(
                    deskripsi.isEmpty ? 'Tidak ada deskripsi' : deskripsi,
                    style: const TextStyle(fontSize: 14, height: 1.6),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }
}
