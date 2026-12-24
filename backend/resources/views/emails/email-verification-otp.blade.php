
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <title>Verifikasi Email GenangLapor</title>
</head>
<body style="font-family: Arial, sans-serif; background-color: #F2F5FA; padding: 30px;">
    <div style="max-width: 500px; margin: auto; background: white; padding: 30px; border-radius: 10px;">

        <h2 style="color: #0056B3;">GenangLapor</h2>

        <p>Halo, <strong>{{ $nama }}</strong>!</p>

        <p>
            Gunakan kode OTP berikut untuk memverifikasi alamat email
            akun GenangLapor kamu:
        </p>

        <div style="background: #F2F5FA; padding: 20px; text-align: center; border-radius: 8px;">
            <h1 style="color: #0056B3; letter-spacing: 8px; margin: 0;">
                {{ $otp }}
            </h1>
        </div>

        <p>
            Kode ini hanya berlaku selama <strong>5 menit</strong>.
            Jangan berikan kode ini kepada siapa pun.
        </p>

        <p>Jika kamu tidak merasa melakukan permintaan ini, abaikan email ini.</p>

        <hr>

        <small style="color: #777;">
            Email otomatis dari GenangLapor. Mohon tidak membalas email ini.
        </small>

    </div>
</body>
</html>
