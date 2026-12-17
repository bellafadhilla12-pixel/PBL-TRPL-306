import 'package:material_ui/material_ui.dart';

class TombolEkspor extends StatefulWidget {
  const TombolEkspor({
    super.key,
    required this.onPdf,
    required this.onExcel,
    this.pdfLabel = 'Cetak PDF',
    this.excelLabel = 'Excel',
    this.color = const Color(0xFF0D735B),
  });

  final Future<void> Function() onPdf;
  final Future<void> Function() onExcel;
  final String pdfLabel;
  final String excelLabel;
  final Color color;

  @override
  State<TombolEkspor> createState() => _TombolEksporState();
}

class _TombolEksporState extends State<TombolEkspor> {
  bool _memproses = false;

  Future<void> _jalankan(Future<void> Function() aksi) async {
    if (_memproses) return;
    setState(() => _memproses = true);

    try {
      await aksi();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal membuat laporan. Silakan coba lagi.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _memproses ? null : () => _jalankan(widget.onPdf),
            icon: _memproses
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.picture_as_pdf_outlined, size: 19),
            label: Text(widget.pdfLabel),
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.color,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _memproses ? null : () => _jalankan(widget.onExcel),
            icon: const Icon(Icons.table_chart_outlined, size: 19),
            label: Text(widget.excelLabel),
            style: OutlinedButton.styleFrom(
              foregroundColor: widget.color,
              side: BorderSide(color: widget.color),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
