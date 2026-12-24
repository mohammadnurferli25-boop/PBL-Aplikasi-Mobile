import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/auth_service.dart';

class VerifyEmailOtpPage extends StatefulWidget {
  final String email;

  const VerifyEmailOtpPage({super.key, required this.email});

  @override
  State<VerifyEmailOtpPage> createState() => _VerifyEmailOtpPageState();
}

class _VerifyEmailOtpPageState extends State<VerifyEmailOtpPage> {
  final formKey = GlobalKey<FormState>();
  final otpController = TextEditingController();
  final AuthService authService = AuthService();

  bool isLoading = false;
  bool isResending = false;

  int remainingSeconds = 300;
  int resendSeconds = 60;

  Timer? countdownTimer;

  @override
  void initState() {
    super.initState();
    startCountdown();
  }

  void startCountdown() {
    countdownTimer?.cancel();

    countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        if (remainingSeconds > 0) {
          remainingSeconds--;
        }

        if (resendSeconds > 0) {
          resendSeconds--;
        }
      });
    });
  }

  String formatTime(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remaining = (seconds % 60).toString().padLeft(2, '0');

    return '$minutes:$remaining';
  }

  Future<void> verifyOtp() async {
    if (!formKey.currentState!.validate()) return;

    setState(() {
      isLoading = true;
    });

    try {
      await authService.verifyEmailOtp(
        email: widget.email,
        otp: otpController.text.trim(),
      );

      if (!mounted) return;

      countdownTimer?.cancel();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Email berhasil diverifikasi. Silakan login.'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> resendOtp() async {
    if (resendSeconds > 0 || isResending) return;

    setState(() {
      isResending = true;
    });

    try {
      await authService.resendEmailOtp(email: widget.email);

      if (!mounted) return;

      setState(() {
        remainingSeconds = 300;
        resendSeconds = 60;
        otpController.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kode OTP baru berhasil dikirim ke email.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isResending = false;
        });
      }
    }
  }

  @override
  void dispose() {
    countdownTimer?.cancel();
    otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final otpExpired = remainingSeconds == 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FC),
      appBar: AppBar(
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Verifikasi Email',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 30),

                const Icon(
                  Icons.mark_email_read_outlined,
                  size: 85,
                  color: Colors.blue,
                ),

                const SizedBox(height: 24),

                const Text(
                  'Verifikasi Alamat Email',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                const Text(
                  'Kami telah mengirimkan kode verifikasi 6 digit ke alamat email:',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                ),

                const SizedBox(height: 10),

                Text(
                  widget.email,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.blue,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 35),

                const Text(
                  'Masukkan Kode OTP',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),

                const SizedBox(height: 10),

                TextFormField(
                  controller: otpController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 12,
                  ),
                  decoration: InputDecoration(
                    hintText: '000000',
                    counterText: '',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.grey),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Colors.blue,
                        width: 2,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Kode OTP wajib diisi.';
                    }

                    if (value.length != 6) {
                      return 'Kode OTP harus terdiri dari 6 digit.';
                    }

                    if (!RegExp(r'^[0-9]{6}$').hasMatch(value)) {
                      return 'Kode OTP hanya boleh berisi angka.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 18),

                Text(
                  otpExpired
                      ? 'Kode OTP telah kedaluwarsa.'
                      : 'Masa berlaku kode: ${formatTime(remainingSeconds)}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: otpExpired ? Colors.red : Colors.grey[700],
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 25),

                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: isLoading || otpExpired ? null : verifyOtp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'Verifikasi Email',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 25),

                const Text(
                  'Belum menerima kode OTP?',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),

                const SizedBox(height: 8),

                TextButton(
                  onPressed: resendSeconds > 0 || isResending
                      ? null
                      : resendOtp,
                  child: isResending
                      ? const Text('Mengirim kode...')
                      : Text(
                          resendSeconds > 0
                              ? 'Kirim ulang dalam ${formatTime(resendSeconds)}'
                              : 'Kirim Ulang Kode OTP',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
