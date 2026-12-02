<?php

namespace App\Support;

/**
 * Pemetaan item harga kategori_sampah ke kelompok besar yang dipakai
 * filter katalog warga (Plastik, Logam, Kertas & Kardus, Limbah, Lainnya).
 */
class KategoriSampah
{
    public const PLASTIK = 'PLASTIK';

    public const LOGAM = 'LOGAM';

    public const KERTAS_KARDUS = 'KERTAS/KARDUS';

    public const LIMBAH = 'LIMBAH';

    public const LAINNYA = 'LAINNYA';

    /**
     * @var array<int, string>
     */
    private const URUTAN = [
        self::PLASTIK,
        self::LOGAM,
        self::KERTAS_KARDUS,
        self::LIMBAH,
        self::LAINNYA,
    ];

    public static function kelompok(string $nama): string
    {
        $nama = strtolower($nama);

        if (self::mengandung($nama, ['aki', 'minyak', 'jelantah', 'limbah', 'oli', 'b3'])) {
            return self::LIMBAH;
        }

        if (self::mengandung($nama, ['kaleng', 'besi', 'alma', 'aluminium', 'logam', 'tembaga', 'kuningan', 'seng'])) {
            return self::LOGAM;
        }

        if (self::mengandung($nama, ['karton', 'kardus', 'buku', 'hvs', 'kertas', 'koran', 'duplek'])) {
            return self::KERTAS_KARDUS;
        }

        if (self::mengandung($nama, ['plastik', 'gelas', 'cup', 'botol', 'ember', 'tutup', 'kresek', 'kaset', 'hdpe', 'asoy'])) {
            return self::PLASTIK;
        }

        return self::LAINNYA;
    }

    public static function label(string $kelompok): string
    {
        return match ($kelompok) {
            self::PLASTIK => 'Plastik',
            self::LOGAM => 'Logam',
            self::KERTAS_KARDUS => 'Kertas & Kardus',
            self::LIMBAH => 'Limbah',
            default => 'Lainnya',
        };
    }

    /**
     * @return array<int, string>
     */
    public static function urutan(): array
    {
        return self::URUTAN;
    }

    /**
     * @param  array<int, string>  $kataKunci
     */
    private static function mengandung(string $teks, array $kataKunci): bool
    {
        foreach ($kataKunci as $kata) {
            if (str_contains($teks, $kata)) {
                return true;
            }
        }

        return false;
    }
}
