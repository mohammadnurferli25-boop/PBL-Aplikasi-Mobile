import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// Alamat API untuk menjalankan Flutter Web di laptop (Edge)
const String baseUrl = 'http://127.0.0.1:8000/api';

// Alamat API untuk mengakses backend dari perangkat lain
const String baseUrlLAN = 'http://192.168.1.5:8000/api';

// Data pengguna yang sedang login.
String? emailPenggunaAktif;
String? rolePenggunaAktif;
String? namaPenggunaAktif;
String? tokenPenggunaAktif;

// Penyimpanan nama pengguna untuk kompatibilitas halaman Profil.
Map<String, String> akunNama = {};

class AuthService {
  // ==========================================
  // LOGIN
  // ==========================================
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/login'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 30));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final user = Map<String, dynamic>.from(data['user']);
        final token = data['token']?.toString();

        if (token == null || token.isEmpty) {
          throw Exception('Token login tidak ditemukan.');
        }

        final prefs = await SharedPreferences.getInstance();

        await prefs.setString('auth_token', token);
        await prefs.setString('user_id', user['id'].toString());
        await prefs.setString('user_name', user['name'] ?? '');
        await prefs.setString('user_email', user['email'] ?? '');
        await prefs.setString('user_role', user['role'] ?? 'masyarakat');

        tokenPenggunaAktif = token;
        emailPenggunaAktif = user['email']?.toString();
        namaPenggunaAktif = user['name']?.toString();
        rolePenggunaAktif = user['role']?.toString();

        if (emailPenggunaAktif != null) {
          akunNama[emailPenggunaAktif!] = namaPenggunaAktif ?? '';
        }

        return user;
      }

      if (response.statusCode == 422) {
        throw Exception('Email atau password salah.');
      }

      if (response.statusCode == 403) {
        throw Exception(
          data['message'] ?? 'Akun tidak aktif atau telah diblokir.',
        );
      }

      throw Exception(data['message'] ?? 'Login gagal. Silakan coba lagi.');
    } catch (e) {
      if (e is Exception) rethrow;

      throw Exception('Tidak dapat terhubung ke server Laravel.');
    }
  }

  // ==========================================
  // REGISTER
  // ==========================================
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/register'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'name': name,
              'email': email,
              'password': password,
              'password_confirmation': password,
            }),
          )
          .timeout(const Duration(seconds: 30));

      final data = jsonDecode(response.body);

      if (response.statusCode == 201) {
        final user = Map<String, dynamic>.from(data['user']);

        // Registrasi hanya membuat akun.
        // Pengguna harus login untuk mendapatkan token.
        return user;
      }

      if (response.statusCode == 422) {
        final errors = data['errors'];

        if (errors is Map && errors.isNotEmpty) {
          final firstError = errors.values.first;

          if (firstError is List && firstError.isNotEmpty) {
            throw Exception(firstError.first.toString());
          }
        }

        throw Exception(data['message'] ?? 'Data registrasi tidak valid.');
      }

      throw Exception(data['message'] ?? 'Registrasi gagal.');
    } catch (e) {
      if (e is Exception) rethrow;

      throw Exception('Tidak dapat terhubung ke server Laravel.');
    }
  }

  // ==========================================
  // UPDATE PROFILE
  // ==========================================
  Future<void> updateProfile({
    required String name,
    required String email,
    String? currentPassword,
    String? newPassword,
  }) async {
    final token = await getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Sesi login tidak ditemukan. Silakan login kembali.');
    }

    final body = <String, dynamic>{'name': name, 'email': email};

    if (newPassword != null && newPassword.isNotEmpty) {
      body['current_password'] = currentPassword;
      body['new_password'] = newPassword;
      body['new_password_confirmation'] = newPassword;
    }

    final response = await http
        .put(
          Uri.parse('$baseUrl/profile'),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 30));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      final user = Map<String, dynamic>.from(data['user']);

      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('user_name', user['name'] ?? '');
      await prefs.setString('user_email', user['email'] ?? '');

      namaPenggunaAktif = user['name']?.toString();
      emailPenggunaAktif = user['email']?.toString();

      if (emailPenggunaAktif != null) {
        akunNama[emailPenggunaAktif!] = namaPenggunaAktif ?? '';
      }

      return;
    }

    if (response.statusCode == 422) {
      final errors = data['errors'];

      if (errors is Map && errors.isNotEmpty) {
        final firstError = errors.values.first;

        if (firstError is List && firstError.isNotEmpty) {
          throw Exception(firstError.first.toString());
        }
      }

      throw Exception(data['message'] ?? 'Data profil tidak valid.');
    }

    if (response.statusCode == 401) {
      throw Exception('Sesi login berakhir. Silakan login kembali.');
    }

    throw Exception(data['message'] ?? 'Gagal memperbarui profil.');
  }

  // ==========================================
  // GET TOKEN
  // ==========================================
  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();

    tokenPenggunaAktif = prefs.getString('auth_token');

    return tokenPenggunaAktif;
  }

  // ==========================================
  // LOAD USER DATA
  // ==========================================
  Future<void> loadUserData() async {
    final prefs = await SharedPreferences.getInstance();

    tokenPenggunaAktif = prefs.getString('auth_token');
    emailPenggunaAktif = prefs.getString('user_email');
    namaPenggunaAktif = prefs.getString('user_name');
    rolePenggunaAktif = prefs.getString('user_role');

    if (emailPenggunaAktif != null) {
      akunNama[emailPenggunaAktif!] = namaPenggunaAktif ?? '';
    }
  }

  // ==========================================
  // LOGOUT
  // ==========================================
  Future<void> logout() async {
    final token = await getToken();

    if (token != null) {
      try {
        await http
            .post(
              Uri.parse('$baseUrl/logout'),
              headers: {
                'Accept': 'application/json',
                'Authorization': 'Bearer $token',
              },
            )
            .timeout(const Duration(seconds: 15));
      } catch (_) {
        // Sesi lokal tetap dihapus jika server tidak terjangkau.
      }
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('auth_token');
    await prefs.remove('user_id');
    await prefs.remove('user_name');
    await prefs.remove('user_email');
    await prefs.remove('user_role');

    tokenPenggunaAktif = null;
    emailPenggunaAktif = null;
    namaPenggunaAktif = null;
    rolePenggunaAktif = null;
  }
}
