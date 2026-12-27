
import 'package:flutter/material.dart';

const Color primaryBlue = Color(0xFF1565C0);
const Color lightBlue = Color(0xFFEAF3FF);
const Color darkText = Color(0xFF1E293B);

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  int selectedIndex = 0;

  final List<Map<String, dynamic>> reports = [
    {
      'name': 'Ahmad Fauzi',
      'location': 'Batam Centre',
      'level': 'Tinggi',
      'description': 'Genangan air cukup tinggi di jalan utama.',
      'status': 'Menunggu',
      'date': '20 November 2026',
      'image': null,
    },
    {
      'name': 'Rizky Pratama',
      'location': 'Batu Aji',
      'level': 'Sedang',
      'description': 'Air menggenangi sebagian badan jalan.',
      'status': 'Diverifikasi',
      'date': '20 November 2026',
      'image': null,
    },
    {
      'name': 'Siti Rahma',
      'location': 'Sekupang',
      'level': 'Rendah',
      'description': 'Terdapat genangan kecil di sekitar pemukiman.',
      'status': 'Selesai',
      'date': '19 November 2026',
      'image': null,
    },
    {
      'name': 'Andi Saputra',
      'location': 'Bengkong',
      'level': 'Tinggi',
      'description': 'Genangan cukup parah setelah hujan deras.',
      'status': 'Menunggu',
      'date': '19 November 2026',
      'image': null,
    },
  ];

  final List<Map<String, String>> users = [
    {'name': 'Ahmad Fauzi', 'email': 'ahmad@email.com'},
    {'name': 'Rizky Pratama', 'email': 'rizky@email.com'},
    {'name': 'Siti Rahma', 'email': 'siti@email.com'},
    {'name': 'Andi Saputra', 'email': 'andi@email.com'},
  ];

  String searchQuery = '';

  int get waiting =>
      reports.where((r) => r['status'] == 'Menunggu').length;

  int get verified =>
      reports.where((r) => r['status'] == 'Diverifikasi').length;

  int get completed =>
      reports.where((r) => r['status'] == 'Selesai').length;

  @override
  Widget build(BuildContext context) {
    final pages = [
      dashboard(),
      reportPage(),
      userPage(),
      profilePage(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FC),
      body: SafeArea(child: pages[selectedIndex]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        onTap: (index) {
          setState(() => selectedIndex = index);
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: primaryBlue,
        unselectedItemColor: Colors.grey,
        backgroundColor: Colors.white,
        selectedFontSize: 12,
        unselectedFontSize: 11,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment_outlined),
            activeIcon: Icon(Icons.assignment),
            label: 'Laporan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outline),
            activeIcon: Icon(Icons.people),
            label: 'Pengguna',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget header(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: darkText,
              )),
          const SizedBox(height: 5),
          Text(subtitle,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.grey,
              )),
        ],
      ),
    );
  }

  Widget dashboard() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
            decoration: const BoxDecoration(
              color: primaryBlue,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(25),
                bottomRight: Radius.circular(25),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Colors.white24,
                      child: Icon(Icons.admin_panel_settings,
                          color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('GenangLapor',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18)),
                          Text('Administrator',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 12)),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(Icons.notifications_outlined,
                          color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                const Text('Selamat Datang, Admin!',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text(
                  'Pantau dan kelola laporan genangan masyarakat.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Ringkasan Laporan',
                    style: TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 14),

                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.5,
                  children: [
                    statCard('Total Laporan', reports.length,
                        Icons.assignment, primaryBlue),
                    statCard('Menunggu', waiting,
                        Icons.pending_actions, Colors.orange),
                    statCard('Diverifikasi', verified,
                        Icons.verified_outlined, Colors.indigo),
                    statCard('Selesai', completed,
                        Icons.check_circle_outline, Colors.green),
                  ],
                ),

                const SizedBox(height: 25),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Laporan Terbaru',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold)),
                    TextButton(
                      onPressed: () {
                        setState(() => selectedIndex = 1);
                      },
                      child: const Text('Lihat Semua'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                ...reports.take(3).map((report) => reportCard(report)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget statCard(
      String title, int value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 25),
          Text('$value',
              style: const TextStyle(
                  fontSize: 23, fontWeight: FontWeight.bold)),
          Text(title,
              style: const TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }

  Widget reportPage() {
    final filtered = reports.where((r) {
      return r['name'].toString().toLowerCase().contains(searchQuery) ||
          r['location'].toString().toLowerCase().contains(searchQuery);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header('Manajemen Laporan',
            'Periksa dan kelola laporan genangan masyarakat.'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TextField(
            onChanged: (value) {
              setState(() => searchQuery = value.toLowerCase());
            },
            decoration: InputDecoration(
              hintText: 'Cari nama atau lokasi...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        const SizedBox(height: 15),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('Laporan tidak ditemukan'))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    return reportCard(filtered[index]);
                  },
                ),
        ),
      ],
    );
  }

  Widget reportCard(Map<String, dynamic> report) {
    return GestureDetector(
      onTap: () => showReportDetail(report),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: const Color(0xFFEDF0F5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: lightBlue,
                  child: Icon(Icons.person, color: primaryBlue),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(report['name'],
                          style: const TextStyle(
                              fontWeight: FontWeight.bold)),
                      Text(report['date'],
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 11)),
                    ],
                  ),
                ),
                statusBadge(report['status']),
              ],
            ),
            const Divider(height: 22),
            Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    color: primaryBlue, size: 18),
                const SizedBox(width: 6),
                Text(report['location'],
                    style: const TextStyle(fontSize: 13)),
                const Spacer(),
                Text('Level ${report['level']}',
                    style: const TextStyle(
                        color: primaryBlue,
                        fontWeight: FontWeight.w600,
                        fontSize: 12)),
              ],
            ),
            const SizedBox(height: 12),
            const Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('Lihat Detail',
                    style: TextStyle(
                        color: primaryBlue,
                        fontWeight: FontWeight.w600,
                        fontSize: 12)),
                Icon(Icons.arrow_forward_ios,
                    size: 12, color: primaryBlue),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget statusBadge(String status) {
    Color color;
    Color background;

    switch (status) {
      case 'Menunggu':
        color = Colors.orange.shade800;
        background = Colors.orange.shade50;
        break;
      case 'Diverifikasi':
        color = Colors.indigo;
        background = Colors.indigo.shade50;
        break;
      case 'Selesai':
        color = Colors.green.shade700;
        background = Colors.green.shade50;
        break;
      default:
        color = Colors.red;
        background = Colors.red.shade50;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(status,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  void showReportDetail(Map<String, dynamic> report) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                  20, 22, 20, MediaQuery.of(context).viewInsets.bottom + 25),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Center(
                      child: Text('Detail Laporan',
                          style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 22),
                    Container(
                      height: 150,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: lightBlue,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.image_outlined,
                              color: primaryBlue, size: 45),
                          SizedBox(height: 8),
                          Text('Foto laporan belum tersedia',
                              style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    detailRow('Pelapor', report['name']),
                    detailRow('Lokasi', report['location']),
                    detailRow('Tingkat Genangan', report['level']),
                    detailRow('Tanggal', report['date']),
                    detailRow('Deskripsi', report['description']),
                    const SizedBox(height: 15),
                    const Text('Status Laporan',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: report['status'],
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: lightBlue,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: [
                        'Menunggu',
                        'Diverifikasi',
                        'Selesai',
                        'Ditolak',
                      ].map((status) {
                        return DropdownMenuItem(
                          value: status,
                          child: Text(status),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setModalState(() => report['status'] = value);
                          setState(() {});
                        }
                      },
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          setState(() {});
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                                content: Text('Status laporan diperbarui')),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.all(15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Simpan Perubahan'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 14)),
        ],
      ),
    );
  }

  Widget userPage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header('Data Pengguna', 'Daftar masyarakat pengguna GenangLapor.'),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: lightBlue,
                      child: Icon(Icons.person, color: primaryBlue),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user['name']!,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold)),
                          Text(user['email']!,
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 12)),
                        ],
                      ),
                    ),
                    const Icon(Icons.verified_user_outlined,
                        color: Colors.green),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget profilePage() {
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 35),
            decoration: const BoxDecoration(
              color: primaryBlue,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(25),
              ),
            ),
            child: const Column(
              children: [
                CircleAvatar(
                  radius: 42,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.admin_panel_settings,
                      color: primaryBlue, size: 45),
                ),
                SizedBox(height: 12),
                Text('Administrator',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold)),
                Text('Admin GenangLapor',
                    style: TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          const SizedBox(height: 25),
          profileMenu(Icons.person_outline, 'Informasi Akun'),
          profileMenu(Icons.security, 'Keamanan'),
          profileMenu(Icons.info_outline, 'Tentang Aplikasi'),
          profileMenu(Icons.logout, 'Keluar', color: Colors.red),
        ],
      ),
    );
  }

  Widget profileMenu(IconData icon, String title,
      {Color color = darkText}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 22),
      leading: Icon(icon, color: color),
      title: Text(title,
          style: TextStyle(
              color: color, fontWeight: FontWeight.w500)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        if (title == 'Keluar') {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Keluar dari Admin?'),
              content: const Text('Apakah Anda yakin ingin keluar?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                  },
                  child: const Text('Keluar',
                      style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
          );
        }
      },
    );
  }
}
