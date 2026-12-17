import 'package:material_ui/material_ui.dart';

import 'package:trim_pbl306/core/network/api_client.dart';

/// Satu alur pengajuan pencairan untuk semua layar warga.
///
/// Selalu mengirim `id_jadwal_pencairan` agar jadwal yang dipakai sama
/// dengan yang terlihat pengguna. Mengembalikan `true` bila pengajuan
/// berhasil dikirim.
Future<bool> ajukanPencairan({
  required BuildContext context,
  required int saldoTersedia,
  int? jadwalId,
  String? jadwalLabel,
}) async {
  if (saldoTersedia <= 0) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Saldo yang dapat dicairkan masih Rp 0.')),
    );
    return false;
  }

  final controller = TextEditingController();
  final nominal = await showDialog<num>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Ajukan Pencairan'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Saldo tersedia: Rp ${_angka(saldoTersedia)}',
            style: const TextStyle(fontSize: 12.5),
          ),
          if (jadwalLabel != null) ...[
            const SizedBox(height: 4),
            Text(
              'Jadwal: $jadwalLabel',
              style: const TextStyle(fontSize: 12),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nominal',
              prefixText: 'Rp ',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () {
            final value = num.tryParse(
              controller.text.replaceAll('.', '').replaceAll(',', '').trim(),
            );
            Navigator.pop(dialogContext, value);
          },
          child: const Text('Kirim'),
        ),
      ],
    ),
  );

  if (nominal == null) return false;
  if (!context.mounted) return false;

  if (nominal < 1000) {
    _pesan(context, 'Nominal pencairan minimal Rp 1.000.');
    return false;
  }
  if (nominal > saldoTersedia) {
    _pesan(context, 'Nominal melebihi saldo tersedia.');
    return false;
  }

  final res = await ApiClient.ajukanPencairan(
    nominal: nominal,
    jadwalId: jadwalId,
  );
  if (!context.mounted) return false;

  _pesan(context, res.isSuccess ? res.message : res.firstError);
  return res.isSuccess;
}

void _pesan(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

String _angka(int value) => value.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => '.',
);
