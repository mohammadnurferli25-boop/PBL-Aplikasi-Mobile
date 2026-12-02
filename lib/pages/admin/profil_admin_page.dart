import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../auth/welcome_page.dart';

class ProfilAdminPage extends StatefulWidget {
  const ProfilAdminPage({super.key});

  @override
  State<ProfilAdminPage> createState() => _ProfilAdminPageState();
}

class _ProfilAdminPageState extends State<ProfilAdminPage> {
  final AuthService authService = AuthService();
  final _formKey = GlobalKey<FormState>();

  late TextEditingController namaController;
  late TextEditingController emailController;

  final passwordLamaController = TextEditingController();
  final passwordBaruController = TextEditingController();
  final konfirmasiPasswordController = TextEditingController();

  late String namaAwal;
  late String emailAwal;

  bool isEditing = false;
  bool isSaving = false;
  bool tampilPasswordLama = false;
  bool tampilPasswordBaru = false;
  bool tampilKonfirmasiPassword = false;

  @override
  void initState() {
    super.initState();

    emailAwal = emailPenggunaAktif ?? '';
    namaAwal =
        namaPenggunaAktif ?? akunNama[emailAwal] ?? emailAwal.split('@').first;

    namaController = TextEditingController(text: namaAwal);
    emailController = TextEditingController(text: emailAwal);
  }

  @override
  void dispose() {
    namaController.dispose();
    emailController.dispose();
    passwordLamaController.dispose();
    passwordBaruController.dispose();
    konfirmasiPasswordController.dispose();
    super.dispose();
  }

  void resetForm() {
    namaController.text = namaAwal;
    emailController.text = emailAwal;
    passwordLamaController.clear();
    passwordBaruController.clear();
    konfirmasiPasswordController.clear();
  }

  Future<void> batalEdit() async {
    final batal = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan perubahan?'),
        content: const Text(
          'Semua perubahan yang belum disimpan akan dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tidak'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );

    if (batal == true && mounted) {
      setState(() {
        resetForm();
        isEditing = false;
      });
    }
  }

  Future<void> simpanPerubahan() async {
    if (isSaving || !_formKey.currentState!.validate()) return;

    final nama = namaController.text.trim();
    final email = emailController.text.trim().toLowerCase();

    final passwordLama = passwordLamaController.text;
    final passwordBaru = passwordBaruController.text;
    final konfirmasi = konfirmasiPasswordController.text;

    final inginGantiPassword =
        passwordLama.isNotEmpty ||
        passwordBaru.isNotEmpty ||
        konfirmasi.isNotEmpty;

    if (inginGantiPassword) {
      if (passwordLama.isEmpty || passwordBaru.isEmpty || konfirmasi.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lengkapi semua kolom password.')),
        );
        return;
      }

      if (passwordBaru.length < 8) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password baru minimal 8 karakter.')),
        );
        return;
      }

      if (passwordBaru != konfirmasi) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Konfirmasi password tidak cocok.')),
        );
        return;
      }
    }

    final konfirmasiSimpan = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Simpan perubahan?'),
        content: const Text(
          'Apakah kamu yakin ingin menyimpan perubahan profil?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Periksa Lagi'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (konfirmasiSimpan != true || !mounted) return;

    setState(() => isSaving = true);

    try {
      await authService.updateProfile(
        name: nama,
        email: email,
        currentPassword: inginGantiPassword ? passwordLama : null,
        newPassword: inginGantiPassword ? passwordBaru : null,
      );

      if (!mounted) return;

      setState(() {
        namaAwal = nama;
        emailAwal = email;
        namaPenggunaAktif = nama;
        emailPenggunaAktif = email;
        akunNama[email] = nama;

        resetForm();
        isEditing = false;
        isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil Admin berhasil diperbarui!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => isSaving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> logout() async {
    final keluar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Apakah kamu yakin ingin keluar dari GenangLapor?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (keluar != true || !mounted) return;

    try {
      await authService.logout();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const WelcomePage()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal keluar: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget inputField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    bool readOnly = false,
    String? Function(String?)? validator,
    bool obscureText = false,
    VoidCallback? toggleVisibility,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      obscureText: obscureText,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF0056B3)),
        suffixIcon: toggleVisibility == null
            ? null
            : IconButton(
                onPressed: toggleVisibility,
                icon: Icon(
                  obscureText ? Icons.visibility_off : Icons.visibility,
                ),
              ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: readOnly ? Colors.grey.shade100 : Colors.white,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5FA),
      appBar: AppBar(
        title: const Text(
          'Profil Admin',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0056B3),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 15),
              const Center(
                child: CircleAvatar(
                  radius: 55,
                  backgroundColor: Color(0xFFDCEBFF),
                  child: Icon(
                    Icons.admin_panel_settings,
                    size: 65,
                    color: Color(0xFF0056B3),
                  ),
                ),
              ),
              const SizedBox(height: 15),
              Center(
                child: Text(
                  namaAwal,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Center(
                child: Text(
                  emailAwal,
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'ADMINISTRATOR',
                    style: TextStyle(
                      color: Color(0xFF0056B3),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 30),

              const Text(
                'Informasi Admin',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 15),

              inputField(
                label: 'Nama Admin',
                controller: namaController,
                icon: Icons.person_outline,
                readOnly: !isEditing,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama tidak boleh kosong.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 15),

              inputField(
                label: 'Email',
                controller: emailController,
                icon: Icons.email_outlined,
                readOnly: !isEditing,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Email tidak boleh kosong.';
                  }
                  final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                  if (!regex.hasMatch(value.trim())) {
                    return 'Format email tidak valid.';
                  }
                  return null;
                },
              ),

              if (isEditing) ...[
                const SizedBox(height: 30),
                const Text(
                  'Ganti Password',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Kosongkan semua kolom jika tidak ingin mengganti password.',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
                const SizedBox(height: 15),

                inputField(
                  label: 'Password Lama',
                  controller: passwordLamaController,
                  icon: Icons.lock_outline,
                  obscureText: !tampilPasswordLama,
                  toggleVisibility: () {
                    setState(() {
                      tampilPasswordLama = !tampilPasswordLama;
                    });
                  },
                ),
                const SizedBox(height: 15),

                inputField(
                  label: 'Password Baru',
                  controller: passwordBaruController,
                  icon: Icons.lock_reset,
                  obscureText: !tampilPasswordBaru,
                  toggleVisibility: () {
                    setState(() {
                      tampilPasswordBaru = !tampilPasswordBaru;
                    });
                  },
                ),
                const SizedBox(height: 15),

                inputField(
                  label: 'Konfirmasi Password Baru',
                  controller: konfirmasiPasswordController,
                  icon: Icons.verified_user_outlined,
                  obscureText: !tampilKonfirmasiPassword,
                  toggleVisibility: () {
                    setState(() {
                      tampilKonfirmasiPassword = !tampilKonfirmasiPassword;
                    });
                  },
                ),
              ],

              const SizedBox(height: 30),

              if (!isEditing)
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      setState(() => isEditing = true);
                    },
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit Profil'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0056B3),
                      foregroundColor: Colors.white,
                    ),
                  ),
                )
              else ...[
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: isSaving ? null : simpanPerubahan,
                    icon: const Icon(Icons.save),
                    label: Text(isSaving ? 'Menyimpan...' : 'Simpan Perubahan'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0056B3),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: isSaving ? null : batalEdit,
                    icon: const Icon(Icons.close),
                    label: const Text('Batalkan Perubahan'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 20),
              SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: logout,
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: const Text(
                    'Keluar dari Akun',
                    style: TextStyle(color: Colors.red),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
