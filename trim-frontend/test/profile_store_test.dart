import 'package:flutter_test/flutter_test.dart';
import 'package:trim_pbl306/core/stores/profile_store.dart';

void main() {
  group('normalisasi nomor', () {
    test('menyeragamkan format lokal dan internasional', () {
      expect(ProfileStore.normalisasiNomor('0812-3456-7890'), '081234567890');
      expect(ProfileStore.normalisasiNomor('+62 812 3456 7890'), '081234567890');
      expect(ProfileStore.normalisasiNomor('6281234567890'), '081234567890');
      expect(ProfileStore.normalisasiNomor('81234567890'), '081234567890');
    });

    test('menolak nomor yang tidak valid', () {
      expect(ProfileStore.nomorValid('081234567890'), isTrue);
      expect(ProfileStore.nomorValid('0212345678'), isFalse);
      expect(ProfileStore.nomorValid('0812'), isFalse);
      expect(ProfileStore.nomorValid('bukan nomor'), isFalse);
    });
  });

  group('tampilan profil', () {
    const profil = ProfilWarga(
      nama: 'Sadek',
      noHp: '089623190844',
      alamat: 'Blok J, No. 21, RT 03, RW 05',
      blok: 'J',
      nomorRumah: '21',
      rt: '03',
      rw: '05',
      statusVerifikasi: 'terverifikasi',
      lamaGabungBulan: 14,
    );

    test('menyusun inisial dan alamat ringkas', () {
      expect(profil.inisial, 'SA');
      expect(profil.blokNomor, 'Blok J No. 21');
      expect(profil.rtRw, 'RT 03 / RW 05');
    });

    test('memberi label status dan lama gabung', () {
      expect(profil.statusLabel, 'Terverifikasi');
      expect(profil.terverifikasi, isTrue);
      expect(profil.lamaGabungLabel, '1 Thn 2 Bln');
    });

    test('memformat nomor whatsapp', () {
      expect(profil.nomorFormatted, '0896-2319-0844');
    });
  });
}

