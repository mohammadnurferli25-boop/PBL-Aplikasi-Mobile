import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../services/auth_service.dart';

class LaporkanGenanganPage extends StatefulWidget {
  const LaporkanGenanganPage({super.key});

  @override
  State<LaporkanGenanganPage> createState() => _LaporkanGenanganPageState();
}

class _LaporkanGenanganPageState extends State<LaporkanGenanganPage> {
  final TextEditingController lokasiController = TextEditingController();

  final TextEditingController deskripsiController = TextEditingController();

  final TextEditingController ketinggianController = TextEditingController();

  double? latitude;
  double? longitude;

  final MapController mapController = MapController();

  bool isLoadingLocation = false;
  bool isSubmitting = false;

  final ImagePicker _picker = ImagePicker();
  XFile? _fotoGenangan;
  Uint8List? _fotoGenanganBytes;

  // ==========================================================
  // KATEGORI GENANGAN OTOMATIS
  // ==========================================================

  int? get ketinggianGenangan {
    return int.tryParse(ketinggianController.text.trim());
  }

  String? get kategoriGenangan {
    final tinggi = ketinggianGenangan;

    if (tinggi == null) return null;
    if (tinggi <= 30) return 'Rendah';
    if (tinggi <= 60) return 'Sedang';

    return 'Tinggi';
  }

  // ==========================================================
  // PETA OPENSTREETMAP
  // ==========================================================

  Widget tampilanPeta() {
    final titikAwal = latitude != null && longitude != null
        ? LatLng(latitude!, longitude!)
        : const LatLng(1.0456, 104.0305);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pilih Titik Lokasi Genangan',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Tekan peta untuk menentukan titik lokasi genangan.',
          style: TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 280,
            child: FlutterMap(
              mapController: mapController,
              options: MapOptions(
                initialCenter: titikAwal,
                initialZoom: 13,
                onTap: (tapPosition, point) {
                  setState(() {
                    latitude = point.latitude;
                    longitude = point.longitude;
                    lokasiController.text =
                        'Lat: ${point.latitude.toStringAsFixed(7)}, '
                        'Lng: ${point.longitude.toStringAsFixed(7)}';
                  });
                },
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                ),
                if (latitude != null && longitude != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: LatLng(latitude!, longitude!),
                        width: 50,
                        height: 50,
                        child: const Icon(
                          Icons.location_pin,
                          color: Colors.red,
                          size: 45,
                        ),
                      ),
                    ],
                  ),
                const RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution('© OpenStreetMap contributors'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // MENGAMBIL LOKASI
  // ==========================================================

  Future<void> getCurrentLocation() async {
    setState(() {
      isLoadingLocation = true;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Aktifkan lokasi/GPS di HP terlebih dahulu.'),
          ),
        );

        setState(() {
          isLoadingLocation = false;
        });

        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        if (!mounted) return;

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Izin lokasi ditolak.')));

        setState(() {
          isLoadingLocation = false;
        });

        return;
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Izin lokasi ditolak permanen. '
              'Aktifkan melalui Pengaturan aplikasi.',
            ),
          ),
        );

        setState(() {
          isLoadingLocation = false;
        });

        return;
      }

      const locationSettings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
      );

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: locationSettings,
      );

      if (!mounted) return;

      setState(() {
        latitude = position.latitude;
        longitude = position.longitude;

        lokasiController.text =
            'Lat: ${position.latitude.toStringAsFixed(7)}, '
            'Lng: ${position.longitude.toStringAsFixed(7)}';

        isLoadingLocation = false;
      });

      mapController.move(
        LatLng(position.latitude, position.longitude),
        16,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoadingLocation = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal mengambil lokasi: $e')));
    }
  }

  // Method utama untuk memilih foto.
  // Otomatis menentukan method berdasarkan platform.
  Future<void> _pilihFoto(ImageSource source) async {
    if (kIsWeb) {
      await _pilihFotoWeb(source);
    } else {
      await _pilihFotoMobile(source);
    }
  }

  // Method lama untuk Android, iOS, dan desktop.
  Future<void> _pilihFotoMobile(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 80,
      );

      if (image == null || !mounted) return;

      setState(() {
        _fotoGenangan = image;
        _fotoGenanganBytes = null;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal mengambil foto: $e')));
    }
  }

  // Method baru khusus Flutter Web.
  Future<void> _pilihFotoWeb(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 80,
      );

      if (image == null || !mounted) return;

      // Membaca foto menjadi bytes agar dapat digunakan di browser.
      final Uint8List bytes = await image.readAsBytes();

      if (!mounted) return;

      setState(() {
        _fotoGenangan = image;
        _fotoGenanganBytes = bytes;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal mengambil foto: $e')));
    }
  }

  // ==========================================================
  // MENGIRIM LAPORAN KE API LARAVEL
  // ==========================================================

  Future<void> _kirimLaporan() async {
    if (isSubmitting) return;

    if (ketinggianController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan ketinggian genangan terlebih dahulu.'),
        ),
      );
      return;
    }

    if (ketinggianGenangan == null || ketinggianGenangan! < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ketinggian genangan tidak valid.')),
      );
      return;
    }

    if (latitude == null || longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan ambil lokasi GPS atau pilih titik pada peta.'),
        ),
      );
      return;
    }

    if (lokasiController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lokasi laporan belum tersedia.')),
      );
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      // Mengambil token pengguna yang sedang login.
      final authService = AuthService();
      final token = await authService.getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Sesi login tidak ditemukan. Silakan login kembali.');
      }

      // Menggunakan baseUrl yang sama dengan AuthService.
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/laporan'),
      );

      // Header autentikasi.
      request.headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      });

      // Data laporan.
      request.fields.addAll({
        'lokasi': lokasiController.text.trim(),
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
        'ketinggian_genangan': ketinggianController.text.trim(),
        'deskripsi': deskripsiController.text.trim(),
      });

      // Mengunggah foto sesuai platform.
      if (_fotoGenangan != null) {
        if (kIsWeb) {
          // Upload khusus Flutter Web.
          if (_fotoGenanganBytes == null) {
            throw Exception('Data foto Web tidak ditemukan.');
          }

          request.files.add(
            http.MultipartFile.fromBytes(
              'foto',
              _fotoGenanganBytes!,
              filename: _fotoGenangan!.name,
            ),
          );
        } else {
          // Upload lama untuk Android, iOS, dan desktop.
          request.files.add(
            await http.MultipartFile.fromPath('foto', _fotoGenangan!.path),
          );
        }
      }

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 60),
      );

      final response = await http.Response.fromStream(streamedResponse);

      String message = 'Gagal mengirim laporan.';
      Map<String, dynamic>? responseData;

      try {
        final decoded = jsonDecode(response.body);

        if (decoded is Map<String, dynamic>) {
          responseData = decoded;
          message = decoded['message']?.toString() ?? message;

          final errors = decoded['errors'];

          if (errors is Map && errors.isNotEmpty) {
            final firstError = errors.values.first;

            if (firstError is List && firstError.isNotEmpty) {
              message = firstError.first.toString();
            }
          }
        }
      } on FormatException {
        // Respons bukan JSON.
      }

      if (!mounted) return;

      if (response.statusCode == 201 && responseData?['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              responseData?['message']?.toString() ??
                  'Laporan berhasil dikirim.',
            ),
            backgroundColor: Colors.green,
          ),
        );

        setState(() {
          lokasiController.clear();
          deskripsiController.clear();
          ketinggianController.clear();

          latitude = null;
          longitude = null;

          _fotoGenangan = null;
          _fotoGenanganBytes = null;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$message (HTTP ${response.statusCode})'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengirim laporan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    lokasiController.dispose();
    deskripsiController.dispose();
    ketinggianController.dispose();

    super.dispose();
  }

  // ==========================================================
  // TAMPILAN FORM LAPORAN
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        title: const Text(
          'Laporkan Genangan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Text(
              'Form Pelaporan',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            const Text(
              'Isi informasi genangan yang Anda temukan.',
              style: TextStyle(color: Colors.grey),
            ),

            const SizedBox(height: 25),

            // =================================================
            // LOKASI
            // =================================================
            const Text(
              'Lokasi Genangan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            TextField(
              controller: lokasiController,
              readOnly: true,
              decoration: InputDecoration(
                hintText: 'Belum ada lokasi',
                prefixIcon: const Icon(Icons.location_on, color: Colors.blue),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: isLoadingLocation ? null : getCurrentLocation,

                icon: isLoadingLocation
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),

                label: Text(
                  isLoadingLocation
                      ? 'Mengambil lokasi...'
                      : 'Gunakan Lokasi Saya',
                ),
              ),
            ),

            const SizedBox(height: 18),

            // =================================================
            // PETA OPENSTREETMAP
            // =================================================
            tampilanPeta(),

            const SizedBox(height: 12),

            // =================================================
            // HASIL LOKASI
            // =================================================
            if (latitude != null && longitude != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Text(
                  'Lokasi berhasil diambil\n'
                  'Latitude: ${latitude!.toStringAsFixed(7)}\n'
                  'Longitude: ${longitude!.toStringAsFixed(7)}',
                  style: const TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

            const SizedBox(height: 20),

            // =================================================
            // KETINGGIAN GENANGAN
            // =================================================
            const Text(
              'Ketinggian Genangan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            TextField(
              controller: ketinggianController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (value) {
                setState(() {});
              },
              decoration: InputDecoration(
                hintText: 'Masukkan ketinggian dalam cm',
                prefixIcon: const Icon(Icons.water_drop, color: Colors.blue),
                suffixText: 'cm',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 10),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade100),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.blue),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      kategoriGenangan == null
                          ? 'Kategori genangan akan ditentukan otomatis.'
                          : 'Kategori genangan: ${kategoriGenangan!}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.blue,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // =================================================
            // DESKRIPSI
            // =================================================
            const Text(
              'Deskripsi',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            TextField(
              controller: deskripsiController,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: 'Jelaskan kondisi genangan...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // =================================================
            // FOTO GENANGAN
            // =================================================
            const Text(
              'Foto Genangan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Column(
              children: [
                Container(
                  width: double.infinity,
                  height: 200,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: _fotoGenangan == null
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.camera_alt_outlined,
                              size: 45,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Belum ada foto genangan',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: kIsWeb
                              ? Image.memory(
                                  _fotoGenanganBytes!,
                                  width: double.infinity,
                                  height: 200,
                                  fit: BoxFit.cover,
                                )
                              : Image.file(
                                  File(_fotoGenangan!.path),
                                  width: double.infinity,
                                  height: 200,
                                  fit: BoxFit.cover,
                                ),
                        ),
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pilihFoto(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('Kamera'),
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pilihFoto(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library),
                        label: const Text('Galeri'),
                      ),
                    ),
                  ],
                ),

                if (_fotoGenangan != null)
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _fotoGenangan = null;
                        _fotoGenanganBytes = null;
                      });
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Hapus foto'),
                  ),
              ],
            ),

            const SizedBox(height: 25),

            // =================================================
            // KIRIM LAPORAN
            // =================================================
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: isSubmitting ? null : _kirimLaporan,

                icon: isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send),

                label: Text(
                  isSubmitting ? 'Mengirim...' : 'Kirim Laporan',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
