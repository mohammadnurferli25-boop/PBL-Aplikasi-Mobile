import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../services/auth_service.dart';

class DetailLaporanAdminPage extends StatefulWidget {
  final Map<String, dynamic> laporan;

  const DetailLaporanAdminPage({super.key, required this.laporan});

  @override
  State<DetailLaporanAdminPage> createState() => _DetailLaporanAdminPageState();
}

class _DetailLaporanAdminPageState extends State<DetailLaporanAdminPage> {
  static const Color warnaUtama = Color(0xFF0056B3);
  static const Color warnaLatar = Color(0xFFF2F5FA);

  late Map<String, dynamic> laporanData;

  bool isProcessing = false;

  @override
  void initState() {
    super.initState();
    laporanData = Map<String, dynamic>.from(widget.laporan);
  }

  // Mengambil informasi pelapor.
  String get namaPelapor {
    final user = laporanData['user'];

    if (user is Map) {
      return user['name']?.toString() ?? 'Nama tidak tersedia';
    }

    return 'Nama tidak tersedia';
  }

  String get emailPelapor {
    final user = laporanData['user'];

    if (user is Map) {
      return user['email']?.toString() ?? 'Email tidak tersedia';
    }

    return 'Email tidak tersedia';
  }

  // Mengambil status laporan.
  String get statusLaporan {
    return laporanData['status']?.toString().toLowerCase() ?? 'menunggu';
  }

  // Menentukan apakah laporan masih bisa diproses.
  bool get bisaDiproses {
    return statusLaporan == 'menunggu';
  }

  // Mengubah status menjadi teks yang mudah dibaca.
  String get teksStatus {
    switch (statusLaporan) {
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
    switch (statusLaporan) {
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
    final tanggal = laporanData['created_at']?.toString();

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
    final foto = laporanData['foto']?.toString().trim();

    if (foto == null || foto.isEmpty || foto == 'null') {
      return null;
    }

    final uri = Uri.tryParse(foto);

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

  // Dialog konfirmasi verifikasi.
  Future<bool> konfirmasiStatus(String status) async {
    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Verifikasi Laporan?',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Apakah kamu yakin ingin memverifikasi laporan ini?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Ya, Verifikasi'),
            ),
          ],
        );
      },
    );

    return hasil ?? false;
  }

  // Dialog untuk meminta alasan penolakan laporan.
  Future<String?> dialogAlasanPenolakan() async {
    final controller = TextEditingController();

    final hasil = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final alasanValid = controller.text.trim().isNotEmpty;

            return AlertDialog(
              title: const Text(
                'Alasan Penolakan',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tuliskan alasan mengapa laporan ini ditolak. '
                    'Alasan ini akan dapat dilihat oleh pelapor.',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: controller,
                    maxLines: 4,
                    maxLength: 1000,
                    decoration: InputDecoration(
                      hintText:
                          'Contoh: Foto tidak menunjukkan kondisi genangan.',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignLabelWithHint: true,
                    ),
                    onChanged: (_) {
                      setDialogState(() {});
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: alasanValid
                      ? () {
                          Navigator.pop(dialogContext, controller.text.trim());
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Tolak Laporan'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();

    return hasil;
  }

  // Mengirim perubahan status dan alasan penolakan ke Laravel.
  Future<void> ubahStatus(String status) async {
    if (isProcessing || !bisaDiproses) return;

    final id = laporanData['id'];

    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ID laporan tidak ditemukan.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    String? alasanPenolakan;

    if (status == 'ditolak') {
      alasanPenolakan = await dialogAlasanPenolakan();

      if (alasanPenolakan == null || !mounted) return;
    } else {
      final setuju = await konfirmasiStatus(status);

      if (!setuju || !mounted) return;
    }

    setState(() {
      isProcessing = true;
    });

    try {
      final token = await AuthService().getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token login tidak ditemukan. Silakan login kembali.');
      }

      final Map<String, dynamic> body = {'status': status};

      if (status == 'ditolak') {
        body['alasan_penolakan'] = alasanPenolakan;
      }

      final response = await http
          .patch(
            Uri.parse('$baseUrl/laporan/$id'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));

      final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};

      if (response.statusCode == 200) {
        if (!mounted) return;

        setState(() {
          laporanData['status'] = status;

          if (status == 'ditolak') {
            laporanData['alasan_penolakan'] = alasanPenolakan;
          } else {
            laporanData['alasan_penolakan'] = null;
          }

          if (data is Map && data['data'] is Map) {
            laporanData.addAll(Map<String, dynamic>.from(data['data']));
          }

          isProcessing = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == 'diverifikasi'
                  ? 'Laporan berhasil diverifikasi.'
                  : 'Laporan berhasil ditolak.',
            ),
            backgroundColor: Colors.green,
          ),
        );
      } else if (response.statusCode == 401) {
        throw Exception('Sesi login berakhir. Silakan login kembali.');
      } else if (response.statusCode == 403) {
        throw Exception('Kamu tidak memiliki akses untuk mengubah laporan.');
      } else if (response.statusCode == 422) {
        String pesan = 'Data yang dikirim tidak valid.';

        if (data is Map) {
          pesan = data['message']?.toString() ?? pesan;

          final errors = data['errors'];

          if (errors is Map &&
              errors['alasan_penolakan'] is List &&
              (errors['alasan_penolakan'] as List).isNotEmpty) {
            pesan = (errors['alasan_penolakan'] as List).first.toString();
          }
        }

        throw Exception(pesan);
      } else {
        final pesan = data is Map ? data['message']?.toString() : null;

        throw Exception(
          pesan ?? 'Gagal mengubah status. Kode: ${response.statusCode}',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isProcessing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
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

  // Widget alasan penolakan.
  Widget tampilanAlasanPenolakan() {
    final alasan = laporanData['alasan_penolakan']?.toString().trim();

    return kartuInformasi(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          judulBagian('Alasan Penolakan', Icons.info_outline),
          const SizedBox(height: 12),
          Text(
            alasan == null || alasan.isEmpty
                ? 'Alasan penolakan tidak tersedia.'
                : alasan,
            style: const TextStyle(
              fontSize: 14,
              height: 1.6,
              color: Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  // Tombol tindakan Admin.
  Widget tombolTindakan() {
    if (!bisaDiproses) {
      return kartuInformasi(
        child: Row(
          children: [
            Icon(Icons.info_outline, color: warnaStatus, size: 23),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Laporan ini sudah diproses dengan status "$teksStatus".',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return kartuInformasi(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          judulBagian('Tindakan Admin', Icons.admin_panel_settings_outlined),
          const SizedBox(height: 8),
          Text(
            'Periksa laporan sebelum menentukan tindakan.',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: isProcessing ? null : () => ubahStatus('diverifikasi'),
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Verifikasi Laporan'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: isProcessing ? null : () => ubahStatus('ditolak'),
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Tolak Laporan'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          if (isProcessing) ...[
            const SizedBox(height: 15),
            const Center(
              child: Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 8),
                  Text(
                    'Memproses perubahan status...',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lokasi = laporanData['lokasi']?.toString() ?? 'Lokasi tidak tersedia';

    final latitude = laporanData['latitude']?.toString() ?? '-';

    final longitude = laporanData['longitude']?.toString() ?? '-';

    final tingkat = laporanData['tingkat_genangan']?.toString() ?? '-';

    final ketinggian = laporanData['ketinggian_genangan']?.toString();

    final deskripsi =
        laporanData['deskripsi']?.toString() ?? 'Tidak ada deskripsi';

    final id = laporanData['id']?.toString() ?? '-';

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

            const SizedBox(height: 16),

            // Alasan penolakan hanya muncul jika status ditolak.
            if (statusLaporan == 'ditolak') ...[
              tampilanAlasanPenolakan(),
              const SizedBox(height: 16),
            ],

            // Tindakan Admin.
            tombolTindakan(),

            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }
}
