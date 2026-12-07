import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/produk/model/produk_verif.dart';
import 'package:bhumilestari_mobile/theme/app_color.dart';

String statusLabel(VerifStatus status) {
  if (status == VerifStatus.pending) return 'Menunggu';
  if (status == VerifStatus.verified) return 'Terverifikasi';
  if (status == VerifStatus.rejected) return 'Ditolak';
  return 'Kedaluwarsa';
}

Color statusColor(VerifStatus status) {
  if (status == VerifStatus.pending) return AppColors.statusPending;
  if (status == VerifStatus.verified) return AppColors.statusVerified;
  if (status == VerifStatus.rejected) return AppColors.statusRejected;
  return AppColors.statusExpired;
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
          Text(
            label,
            style: GoogleFonts.prompt(fontSize: 16, color: AppColors.textDark),
          ),
          const SizedBox(height: 8),
          Text(
            '$value',
            style: GoogleFonts.prompt(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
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
      color: AppColors.forestGreen,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<VerifStatus?>(
          value: value,
          isExpanded: true,
          dropdownColor: AppColors.forestGreen,
          iconEnabledColor: Colors.white,
          style: GoogleFonts.prompt(color: Colors.white, fontSize: 13),
          hint: Text(
            'Filter Berdasarkan Status',
            style: GoogleFonts.prompt(color: Colors.white, fontSize: 13),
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
        style: GoogleFonts.prompt(fontSize: 12, color: AppColors.textDark),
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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.picture_as_pdf_outlined,
            size: 18,
            color: AppColors.forestGreen,
          ),
          const SizedBox(width: 6),
          Text(
            'Lihat Dokumen',
            style: GoogleFonts.prompt(
              fontSize: 13,
              color: AppColors.forestGreen,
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
            backgroundColor: AppColors.forestGreen,
            shape: const RoundedRectangleBorder(),
            minimumSize: const Size(0, 34),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          child: Text('Setujui', style: GoogleFonts.prompt(fontSize: 12)),
        ),
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: onReject,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.darkRed,
            side: const BorderSide(color: AppColors.darkRed),
            shape: const RoundedRectangleBorder(),
            minimumSize: const Size(0, 34),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          child: Text('Tolak', style: GoogleFonts.prompt(fontSize: 12)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bold = GoogleFonts.prompt(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: AppColors.textDark,
    );
    final p = product;

    final List<Widget> content = [
      Padding(
        padding: const EdgeInsets.only(right: 96),
        child: Text(p.name, style: bold.copyWith(fontSize: 15)),
      ),
      const SizedBox(height: 12),
      Text('Penjual : ${p.seller.storeName}', style: bold),
      const SizedBox(height: 10),
      Text(
        formatTanggal(p.createdDate),
        style: GoogleFonts.prompt(fontSize: 15, color: AppColors.textDark),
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
          style: GoogleFonts.prompt(fontSize: 12, color: AppColors.darkRed),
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
      child: Text(
        'Belum ada produk untuk filter ini.',
        textAlign: TextAlign.center,
        style: GoogleFonts.prompt(color: AppColors.textGrey),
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
            style: GoogleFonts.prompt(color: AppColors.darkRed),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onRetry,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.forestGreen,
              side: const BorderSide(color: AppColors.forestGreen),
              shape: const RoundedRectangleBorder(),
            ),
            child: Text('Coba lagi', style: GoogleFonts.prompt()),
          ),
        ],
      ),
    );
  }
}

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
      title: Text('Tolak Produk', style: GoogleFonts.prompt(fontSize: 16)),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          maxLines: 4,
          maxLength: 500,
          style: GoogleFonts.prompt(),
          decoration: InputDecoration(
            hintText: 'Tulis alasan penolakan',
            hintStyle: GoogleFonts.prompt(),
            errorStyle: GoogleFonts.prompt(),
            border: const OutlineInputBorder(borderRadius: BorderRadius.zero),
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
          child: Text('Batal', style: GoogleFonts.prompt()),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, _controller.text.trim());
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.darkRed,
            shape: const RoundedRectangleBorder(),
          ),
          child: Text('Kirim penolakan', style: GoogleFonts.prompt()),
        ),
      ],
    );
  }
}
