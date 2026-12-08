<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="robots" content="noindex, nofollow">
    <title>Atur Kata Sandi Baru — TRIM</title>
    <style>
        :root {
            --hijau: #0F6E56;
            --hijau-muda: #59C8A8;
            --krem: #F3F1E9;
            --kartu: #FFFCF8;
            --teks: #1F2A26;
            --abu: #6B7280;
            --merah: #B42318;
            --merah-bg: #FEF3F2;
        }

        * { box-sizing: border-box; }

        body {
            margin: 0;
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            padding: 24px 16px;
            background: var(--krem);
            color: var(--teks);
            font-family: 'Segoe UI', system-ui, -apple-system, sans-serif;
        }

        .kartu {
            width: 100%;
            max-width: 420px;
            background: var(--kartu);
            border-radius: 22px;
            padding: 28px 24px;
            box-shadow: 0 18px 40px rgba(15, 110, 86, .16);
        }

        .logo {
            width: 54px;
            height: 54px;
            margin: 0 auto 16px;
            border-radius: 50%;
            background: var(--hijau);
            display: flex;
            align-items: center;
            justify-content: center;
        }

        .logo svg { width: 30px; height: 30px; fill: #fff; }

        h1 {
            margin: 0 0 6px;
            font-size: 20px;
            text-align: center;
        }

        .subjudul {
            margin: 0 0 18px;
            font-size: 13px;
            line-height: 1.5;
            text-align: center;
            color: var(--abu);
        }

        .akun {
            margin: 0 0 20px;
            padding: 10px 14px;
            border-radius: 12px;
            background: #E7F3EE;
            color: var(--hijau);
            font-size: 12.5px;
            font-weight: 600;
            text-align: center;
        }

        label {
            display: block;
            margin: 0 0 6px;
            font-size: 12.5px;
            font-weight: 600;
        }

        input[type="password"] {
            width: 100%;
            padding: 13px 14px;
            margin-bottom: 14px;
            border: 1px solid #D5D9D2;
            border-radius: 12px;
            font-size: 14px;
            background: #fff;
        }

        input[type="password"]:focus {
            outline: none;
            border-color: var(--hijau-muda);
            box-shadow: 0 0 0 3px rgba(89, 200, 168, .25);
        }

        button {
            width: 100%;
            padding: 14px;
            border: none;
            border-radius: 12px;
            background: var(--hijau);
            color: #fff;
            font-size: 14px;
            font-weight: 700;
            cursor: pointer;
        }

        button:hover { background: #0B5A46; }

        .petunjuk {
            margin: 10px 0 0;
            font-size: 11.5px;
            line-height: 1.5;
            color: var(--abu);
        }

        .alert {
            margin: 0 0 16px;
            padding: 12px 14px;
            border-radius: 12px;
            background: var(--merah-bg);
            border: 1px solid #FDA29B;
            color: var(--merah);
            font-size: 12.5px;
            line-height: 1.5;
        }

        .alert ul { margin: 0; padding-left: 18px; }

        .status {
            text-align: center;
        }

        .status .ikon {
            width: 62px;
            height: 62px;
            margin: 0 auto 16px;
            border-radius: 50%;
            display: flex;
            align-items: center;
            justify-content: center;
            background: #E7F3EE;
            color: var(--hijau);
            font-size: 30px;
        }

        .status.gagal .ikon {
            background: var(--merah-bg);
            color: var(--merah);
        }

        .status p {
            font-size: 13px;
            line-height: 1.6;
            color: var(--abu);
            margin: 0 0 8px;
        }

        .kaki {
            margin: 18px 0 0;
            font-size: 10.5px;
            text-align: center;
            color: #9CA3AF;
        }
    </style>
</head>
<body>
    <main class="kartu">
        <div class="logo" aria-hidden="true">
            <svg viewBox="0 0 24 24"><path d="M12 2 4 6v6c0 5 3.4 8.6 8 10 4.6-1.4 8-5 8-10V6l-8-4Zm0 5 4 2v3c0 3.2-1.9 5.6-4 6.7-2.1-1.1-4-3.5-4-6.7V9l4-2Z"/></svg>
        </div>

        @if (! $valid)
            <div class="status gagal">
                <div class="ikon">!</div>
                <h1>Tautan Tidak Berlaku</h1>
                <p>Tautan reset sandi sudah kedaluwarsa, sudah dipakai, atau tidak valid.</p>
                <p>Minta tautan baru dari halaman profil aplikasi TRIM Anda.</p>
            </div>
        @elseif ($done)
            <div class="status">
                <div class="ikon">&#10003;</div>
                <h1>Kata Sandi Diperbarui</h1>
                <p>Kata sandi akun {{ $akun }} berhasil diganti.</p>
                <p>Semua sesi lain telah dikeluarkan. Silakan buka aplikasi TRIM dan login kembali dengan kata sandi baru.</p>
            </div>
        @else
            <h1>Atur Kata Sandi Baru</h1>
            <p class="subjudul">Buat kata sandi baru untuk akun berikut.</p>
            <p class="akun">{{ $akun }}</p>

            @if ($errors->any())
                <div class="alert">
                    <ul>
                        @foreach ($errors->all() as $error)
                            <li>{{ $error }}</li>
                        @endforeach
                    </ul>
                </div>
            @endif

            <form method="POST" action="{{ route('password.reset-link.update', ['idToken' => $idToken, 'token' => $token], false) }}">
                @csrf

                <label for="password">Kata Sandi Baru</label>
                <input
                    id="password"
                    name="password"
                    type="password"
                    autocomplete="new-password"
                    minlength="8"
                    required
                    autofocus
                >

                <label for="password_confirmation">Konfirmasi Kata Sandi Baru</label>
                <input
                    id="password_confirmation"
                    name="password_confirmation"
                    type="password"
                    autocomplete="new-password"
                    minlength="8"
                    required
                >

                <button type="submit">Simpan Kata Sandi Baru</button>
                <p class="petunjuk">
                    Minimal 8 karakter dan harus mengandung huruf serta angka.
                    Tautan ini hanya dapat dipakai sekali.
                </p>
            </form>
        @endif

        <p class="kaki">TRIM — Bank Sampah Plamo Garden</p>
    </main>
</body>
</html>
