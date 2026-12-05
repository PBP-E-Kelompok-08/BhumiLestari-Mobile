import 'package:flutter/material.dart';
import 'package:bhumilestari_mobile/produk/model/produk_verif.dart';

const verifBg = Color(0xFFE9F1D3);
const verifInk = Color(0xFF1F2D2A);
const verifMuted = Color(0xFF8A8F8C);
const verifForest = Color(0xFF4D665A);
const verifDanger = Color(0xFFB3402F);

String statusLabel(VerifStatus status) {
  if (status == VerifStatus.pending) return 'Menunggu';
  if (status == VerifStatus.verified) return 'Terverifikasi';
  if (status == VerifStatus.rejected) return 'Ditolak';
  return 'Kedaluwarsa';
}

Color statusColor(VerifStatus status) {
  if (status == VerifStatus.pending) return const Color(0xFFFFD25E);
  if (status == VerifStatus.verified) return const Color(0xFFA9BF7A);
  if (status == VerifStatus.rejected) return const Color(0xFFF2B8B0);
  return const Color(0xFFD9D9D9);
}

String formatTanggal(DateTime d) {
  const bulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  return '${d.day} ${bulan[d.month - 1]} ${d.year}';
}

class SummaryCard extends StatelessWidget {
  final String label;
  final int value;

  const SummaryCard({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 16, color: verifInk)),
          const SizedBox(height: 8),
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: verifInk,
            ),
          ),
        ],
      ),
    );
  }
}

class StatusFilter extends StatelessWidget {
  final VerifStatus? value;
  final ValueChanged<VerifStatus?> onChanged;

  const StatusFilter({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final items = <DropdownMenuItem<VerifStatus?>>[];
    items.add(
      const DropdownMenuItem<VerifStatus?>(value: null, child: Text('Semua')),
    );
    for (final s in VerifStatus.values) {
      items.add(
        DropdownMenuItem<VerifStatus?>(value: s, child: Text(statusLabel(s))),
      );
    }

    return Container(
      color: verifForest,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<VerifStatus?>(
          value: value,
          isExpanded: true,
          dropdownColor: verifForest,
          iconEnabledColor: Colors.white,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          hint: const Text(
            'Filter Berdasarkan Status',
            style: TextStyle(color: Colors.white, fontSize: 13),
          ),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final VerifStatus status;

  const StatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
      decoration: BoxDecoration(
        color: statusColor(status),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        statusLabel(status),
        style: const TextStyle(fontSize: 12, color: verifInk),
      ),
    );
  }
}

class VerifProductCard extends StatelessWidget {
  final VerifProduct product;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onOpenDocument;

  const VerifProductCard({
    super.key,
    required this.product,
    required this.onApprove,
    required this.onReject,
    required this.onOpenDocument,
  });

  Widget buildDocumentLink() {
    return InkWell(
      onTap: onOpenDocument,
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.picture_as_pdf_outlined, size: 18, color: verifForest),
          SizedBox(width: 6),
          Text(
            'Lihat Dokumen',
            style: TextStyle(
              fontSize: 13,
              color: verifForest,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildActionButtons() {
    return Row(
      children: [
        FilledButton(
          onPressed: onApprove,
          style: FilledButton.styleFrom(
            backgroundColor: verifForest,
            shape: const RoundedRectangleBorder(),
            minimumSize: const Size(0, 34),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          child: const Text('Setujui', style: TextStyle(fontSize: 12)),
        ),
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: onReject,
          style: OutlinedButton.styleFrom(
            foregroundColor: verifDanger,
            side: const BorderSide(color: verifDanger),
            shape: const RoundedRectangleBorder(),
            minimumSize: const Size(0, 34),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          child: const Text('Tolak', style: TextStyle(fontSize: 12)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const bold = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: verifInk,
    );
    final p = product;

    final List<Widget> content = [
      Padding(
        // sisakan ruang agar tidak tertutup chip
        padding: const EdgeInsets.only(right: 96),
        child: Text(p.name, style: bold.copyWith(fontSize: 15)),
      ),
      const SizedBox(height: 12),
      Text('Penjual : ${p.seller.storeName}', style: bold),
      const SizedBox(height: 10),
      Text(
        formatTanggal(p.createdDate),
        style: const TextStyle(fontSize: 15, color: verifInk),
      ),
    ];

    if (p.hasDocument) {
      content.add(const SizedBox(height: 10));
      content.add(buildDocumentLink());
    }

    if (p.status == VerifStatus.rejected && p.verificationSummary.isNotEmpty) {
      content.add(const SizedBox(height: 10));
      content.add(
        Text(
          p.verificationSummary,
          style: const TextStyle(fontSize: 12, color: verifDanger),
        ),
      );
    }

    if (p.status == VerifStatus.pending) {
      content.add(const SizedBox(height: 12));
      content.add(buildActionButtons());
    }

    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: content,
          ),
          Positioned(top: -6, right: -4, child: StatusChip(status: p.status)),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(20),
      child: const Text(
        'Belum ada produk untuk filter ini.',
        textAlign: TextAlign.center,
        style: TextStyle(color: verifMuted),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ErrorState({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: verifDanger),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onRetry,
            style: OutlinedButton.styleFrom(
              foregroundColor: verifForest,
              side: const BorderSide(color: verifForest),
              shape: const RoundedRectangleBorder(),
            ),
            child: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }
}

// ---------- Dialog tolak (alasan wajib diisi, maks. 500 karakter sesuai API) ----------
class RejectDialog extends StatefulWidget {
  const RejectDialog({super.key});

  @override
  State<RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<RejectDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: const RoundedRectangleBorder(),
      title: const Text('Tolak Produk', style: TextStyle(fontSize: 16)),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          maxLines: 4,
          maxLength: 500,
          decoration: const InputDecoration(
            hintText: 'Tulis alasan penolakan',
            border: OutlineInputBorder(borderRadius: BorderRadius.zero),
          ),
          validator: (v) {
            if (v == null || v.trim().isEmpty) {
              return 'Alasan penolakan wajib diisi';
            }
            return null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, _controller.text.trim());
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: verifDanger,
            shape: const RoundedRectangleBorder(),
          ),
          child: const Text('Kirim penolakan'),
        ),
      ],
    );
  }
}
