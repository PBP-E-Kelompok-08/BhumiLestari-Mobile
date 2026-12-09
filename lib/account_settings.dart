import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';
import 'package:bhumilestari_mobile/theme/app_color.dart';
import 'package:bhumilestari_mobile/user/account_service.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';
import 'package:bhumilestari_mobile/widgets/app_bottom_navigation.dart';

// Batas yang sama dengan validasi Django (forms.py & serializers.py).
// Server tetap memvalidasi ulang; cek di sini hanya supaya user cepat tahu.
const _maxLogoBytes = 2 * 1024 * 1024;
const _maxAddressLength = 500;
final _phonePattern = RegExp(r'^\+?\d{8,15}$');
final _accountNumberPattern = RegExp(r'^\d{8,20}$');

/// Pengaturan akun buyer/seller, mengikuti halaman /users/settings/ di Django.
class PengaturanAkunPage extends StatefulWidget {
  const PengaturanAkunPage({super.key});

  @override
  State<PengaturanAkunPage> createState() => _PengaturanAkunPageState();
}

class _PengaturanAkunPageState extends State<PengaturanAkunPage> {
  final _service = AccountService(UserSession.apiClient);

  bool _loading = true;
  String? _error;
  Map<String, dynamic> _user = {};
  PaymentMethodsData _payments = const PaymentMethodsData(
    providers: {},
    methods: [],
  );

  bool get _isSeller => _user['is_seller'] == true;
  bool get _isAdmin => _user['role'] == 'admin';
  String get _currentName => '${_user['current_name'] ?? ''}'.trim().isNotEmpty
      ? '${_user['current_name']}'.trim()
      : '${_user['username'] ?? ''}';

  AppUserRole get _role => switch ('${_user['role'] ?? ''}') {
    'seller' => AppUserRole.seller,
    'admin' => AppUserRole.admin,
    'buyer' => AppUserRole.buyer,
    _ => AppUserRole.guest,
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _service.fetchProfile(),
        _service.fetchPaymentMethods(),
      ]);
      if (!mounted) return;
      final user = results[0] as Map<String, dynamic>;
      UserSession.user = user;
      setState(() {
        _user = user;
        _payments = results[1] as PaymentMethodsData;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      if (e is ApiException && e.statusCode == 401) {
        await _goToLogin('Sesi login berakhir. Silakan login kembali.');
        return;
      }
      setState(() {
        _error = apiErrorMessage(e);
        _loading = false;
      });
    }
  }

  Future<void> _reloadPayments() async {
    try {
      final payments = await _service.fetchPaymentMethods();
      if (mounted) setState(() => _payments = payments);
    } catch (e) {
      if (mounted) _snack(apiErrorMessage(e), error: true);
    }
  }

  Future<void> _goToLogin(String message) async {
    await UserSession.clearLocal();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context)
        .pushNamedAndRemoveUntil(AppRouteNames.login, (route) => false);
    messenger.showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  void _snack(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? AppColors.darkRed : AppColors.forestGreen,
      ),
    );
  }

  // ---------- Aksi ----------

  Future<void> _openEditProfile() async {
    final updated = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _EditProfileDialog(
        service: _service,
        isSeller: _isSeller,
        name: _currentName,
        phone: '${_user['phone'] ?? ''}',
        address: '${_user['address'] ?? ''}',
        logoUrl: _user['logo_url'] as String?,
      ),
    );
    if (updated == null || !mounted) return;
    UserSession.user = updated;
    setState(() => _user = updated);
    _snack('Perubahan berhasil disimpan.');
  }

  Future<void> _openChangePassword() async {
    final message = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ChangePasswordDialog(service: _service),
    );
    if (message != null && mounted) _snack(message);
  }

  Future<void> _openAddPayment() async {
    final message = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _AddPaymentDialog(service: _service, providers: _payments.providers),
    );
    if (message == null || !mounted) return;
    _snack(message);
    await _reloadPayments();
  }

  Future<void> _deletePayment(PaymentMethodItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Hapus metode pembayaran?', style: _titleStyle),
        content: Text(
          '${item.provider} · ${item.maskedNumber}',
          style: GoogleFonts.prompt(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.darkRed),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final message = await _service.deletePaymentMethod(item.id);
      if (!mounted) return;
      _snack(message);
      await _reloadPayments();
    } catch (e) {
      if (mounted) _snack(apiErrorMessage(e), error: true);
    }
  }

  Future<void> _openDeleteAccount() async {
    final message = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _DeleteAccountDialog(service: _service, isSeller: _isSeller),
    );
    if (message != null && mounted) await _goToLogin(message);
  }

  // ---------- Tampilan ----------

  TextStyle get _titleStyle => GoogleFonts.changa(
    fontSize: 16,
    fontWeight: FontWeight.bold,
    color: AppColors.textDark,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: _user.isEmpty
          ? null
          : AppBottomNavigationBar(
              role: _role,
              currentRoute: AppRouteNames.profile,
              profileLabel: _currentName,
            ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.forestGreen),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: GoogleFonts.prompt(fontSize: 13),
              ),
              const SizedBox(height: 12),
              _ActionButton(label: 'Coba Lagi', onPressed: _load),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      color: AppColors.forestGreen,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
        children: [
          Row(
            children: [
              if (Navigator.of(context).canPop())
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              Text('Pengaturan Akun', style: _titleStyle),
            ],
          ),
          const SizedBox(height: 16),
          _buildAccountInfo(),
          const SizedBox(height: 16),
          _buildPasswordCard(),
          if (!_isAdmin) ...[const SizedBox(height: 16), _buildPaymentCard()],
        ],
      ),
    );
  }

  Widget _card(List<Widget> children) => Container(
    color: Colors.white,
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );

  Widget _infoRow(String label, String? value, {String? emptyNote}) {
    final hasValue = value != null && value.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.changa(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hasValue ? value : (emptyNote ?? '-'),
            style: GoogleFonts.prompt(
              fontSize: 12,
              color: hasValue ? AppColors.textDark : AppColors.textGrey,
              fontStyle: hasValue ? FontStyle.normal : FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountInfo() {
    final phone = '${_user['phone'] ?? ''}';
    return _card([
      Text('Informasi Akun', style: _titleStyle),
      const SizedBox(height: 12),
      _Avatar(url: _user['logo_url'] as String?),
      _infoRow(_isSeller ? 'Nama Toko' : 'Nama Lengkap', _currentName),
      _infoRow('Email Akun', '${_user['masked_email'] ?? ''}'),
      _infoRow(
        'Nomor Telepon',
        phone.isEmpty ? null : maskPhone(phone),
        emptyNote: 'Belum ada nomor telepon. Harap isi nomor telepon Anda.',
      ),
      _infoRow(
        'Alamat',
        '${_user['address'] ?? ''}',
        emptyNote: 'Belum ada alamat. Harap isi alamat Anda.',
      ),
      const SizedBox(height: 20),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _ActionButton(label: 'Edit Profile', onPressed: _openEditProfile),
          if (!_isAdmin)
            _ActionButton(
              label: 'Hapus Akun',
              color: AppColors.darkRed,
              onPressed: _openDeleteAccount,
            ),
        ],
      ),
    ]);
  }

  Widget _buildPasswordCard() {
    return _card([
      Text('Ganti Password', style: _titleStyle),
      _infoRow('Password', '********'),
      const SizedBox(height: 16),
      _ActionButton(label: 'Perbarui Password', onPressed: _openChangePassword),
    ]);
  }

  Widget _buildPaymentCard() {
    final methods = _payments.methods;
    return _card([
      Text(
        _isSeller ? 'Rekening Pencairan Dana' : 'Pembayaran',
        style: _titleStyle,
      ),
      const SizedBox(height: 8),
      if (methods.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'Belum ada rekening atau e-wallet. '
            'Harap tambahkan metode pembayaran Anda.',
            style: GoogleFonts.prompt(
              fontSize: 12,
              color: AppColors.textGrey,
              fontStyle: FontStyle.italic,
            ),
          ),
        )
      else
        for (final item in methods)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.only(left: 10),
            color: Colors.grey.shade200,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${item.typeLabel} · ${item.provider} · ${item.maskedNumber}',
                    style: GoogleFonts.prompt(fontSize: 12),
                  ),
                ),
                TextButton(
                  onPressed: () => _deletePayment(item),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.darkRed,
                  ),
                  child: Text('Hapus', style: GoogleFonts.prompt(fontSize: 12)),
                ),
              ],
            ),
          ),
      const SizedBox(height: 8),
      _ActionButton(
        label: '+ Tambah Metode Pembayaran',
        onPressed: _openAddPayment,
      ),
    ]);
  }
}

/// Sembunyikan bagian tengah nomor telepon, contoh: 0812******89.
String maskPhone(String phone) {
  if (phone.length <= 6) return phone;
  return phone.substring(0, 4) +
      '*' * (phone.length - 6) +
      phone.substring(phone.length - 2);
}

// ---------- Komponen kecil ----------

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.onPressed,
    this.color = AppColors.forestGreen,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: loading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: const RoundedRectangleBorder(),
      ),
      child: loading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(label, style: GoogleFonts.prompt(fontSize: 12)),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({this.url, this.bytes});

  final String? url;
  final Uint8List? bytes;

  @override
  Widget build(BuildContext context) {
    final placeholder = Icon(
      Icons.person,
      size: 40,
      color: Colors.grey.shade600,
    );
    Widget? image;
    if (bytes != null) {
      image = Image.memory(bytes!, fit: BoxFit.cover);
    } else if (url != null && url!.isNotEmpty) {
      image = Image.network(
        url!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      );
    }
    return CircleAvatar(
      radius: 30,
      backgroundColor: Colors.grey.shade300,
      child: image == null
          ? placeholder
          : ClipOval(child: SizedBox(width: 60, height: 60, child: image)),
    );
  }
}

InputDecoration _fieldDecoration({String? hint}) => InputDecoration(
  filled: true,
  fillColor: Colors.grey.shade200,
  border: InputBorder.none,
  hintText: hint,
  hintStyle: GoogleFonts.prompt(fontSize: 12),
  errorMaxLines: 3,
  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
);

Widget _fieldLabel(String text) => Padding(
  padding: const EdgeInsets.only(top: 14, bottom: 6),
  child: Text(
    text,
    style: GoogleFonts.changa(
      fontSize: 14,
      fontWeight: FontWeight.bold,
      color: AppColors.textDark,
    ),
  ),
);

/// Kerangka dialog form: judul, isi, pesan error server, tombol Batal/Simpan.
class _FormDialog extends StatelessWidget {
  const _FormDialog({
    required this.title,
    required this.formKey,
    required this.children,
    required this.submitLabel,
    required this.onSubmit,
    required this.submitting,
    this.error,
    this.submitColor = AppColors.forestGreen,
  });

  final String title;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;
  final String submitLabel;
  final VoidCallback onSubmit;
  final bool submitting;
  final String? error;
  final Color submitColor;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(),
      title: Text(
        title,
        style: GoogleFonts.changa(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppColors.textDark,
        ),
      ),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...children,
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      error!,
                      style: GoogleFonts.prompt(
                        fontSize: 12,
                        color: AppColors.darkRed,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: submitting ? null : () => Navigator.pop(context),
          child: Text('Batal', style: GoogleFonts.prompt(fontSize: 12)),
        ),
        _ActionButton(
          label: submitLabel,
          color: submitColor,
          loading: submitting,
          onPressed: onSubmit,
        ),
      ],
    );
  }
}

// ---------- Dialog: Edit Profile ----------

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({
    required this.service,
    required this.isSeller,
    required this.name,
    required this.phone,
    required this.address,
    this.logoUrl,
  });

  final AccountService service;
  final bool isSeller;
  final String name;
  final String phone;
  final String address;
  final String? logoUrl;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.name);
  late final _phone = TextEditingController(text: widget.phone);
  late final _address = TextEditingController(text: widget.address);
  PlatformFile? _logo;
  Uint8List? _logoBytes;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png'],
    );
    if (picked.isEmpty) return;
    final file = picked.first;
    final ext = file.name.split('.').last.toLowerCase();
    if (!['jpg', 'jpeg', 'png'].contains(ext)) {
      setState(() => _error = 'Logo harus berformat JPG atau PNG');
      return;
    }
    final size = await file.length() ?? 0;
    if (size > _maxLogoBytes) {
      setState(() => _error = 'Ukuran logo maksimal 2 MB');
      return;
    }
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _logo = file;
      _logoBytes = bytes;
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      http.MultipartFile? logo;
      if (_logo != null && _logoBytes != null) {
        final isPng = _logo!.name.toLowerCase().endsWith('.png');
        logo = http.MultipartFile.fromBytes(
          'logo',
          _logoBytes!,
          filename: _logo!.name,
          contentType: MediaType('image', isPng ? 'png' : 'jpeg'),
        );
      }
      final user = await widget.service.updateProfile(
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        address: _address.text.trim(),
        logo: logo,
      );
      if (mounted) Navigator.pop(context, user);
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = apiErrorMessage(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxName = widget.isSeller ? 100 : 150;
    return _FormDialog(
      title: 'Edit Profile',
      formKey: _formKey,
      submitLabel: 'Simpan',
      submitting: _submitting,
      error: _error,
      onSubmit: _submit,
      children: [
        Row(
          children: [
            _Avatar(url: widget.logoUrl, bytes: _logoBytes),
            const SizedBox(width: 16),
            Expanded(
              child: OutlinedButton(
                onPressed: _submitting ? null : _pickLogo,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textDark,
                  backgroundColor: AppColors.lightGreen,
                  side: BorderSide.none,
                  shape: const RoundedRectangleBorder(),
                ),
                child: Text(
                  _logo == null ? 'Ganti Logo' : _logo!.name,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.prompt(fontSize: 12),
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            'JPG/PNG, maksimal 2 MB.',
            style: GoogleFonts.prompt(fontSize: 11, color: AppColors.textGrey),
          ),
        ),
        _fieldLabel(widget.isSeller ? 'Nama Toko' : 'Nama Lengkap'),
        TextFormField(
          controller: _name,
          maxLength: maxName,
          style: GoogleFonts.prompt(fontSize: 12),
          decoration: _fieldDecoration(),
          validator: (value) {
            final v = (value ?? '').trim();
            if (v.isEmpty) return 'Nama wajib diisi.';
            if (v.length > maxName) return 'Nama maksimal $maxName karakter.';
            return null;
          },
        ),
        _fieldLabel('Nomor Telepon'),
        TextFormField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          style: GoogleFonts.prompt(fontSize: 12),
          decoration: _fieldDecoration(hint: 'Contoh: 081234567890'),
          validator: (value) {
            final v = (value ?? '').trim();
            if (v.isNotEmpty && !_phonePattern.hasMatch(v)) {
              return 'Nomor telepon harus 8 sampai 15 digit angka '
                  '(boleh diawali +).';
            }
            return null;
          },
        ),
        _fieldLabel('Alamat'),
        TextFormField(
          controller: _address,
          maxLines: 3,
          maxLength: _maxAddressLength,
          style: GoogleFonts.prompt(fontSize: 12),
          decoration: _fieldDecoration(),
          validator: (value) => (value ?? '').trim().length > _maxAddressLength
              ? 'Alamat maksimal $_maxAddressLength karakter.'
              : null,
        ),
      ],
    );
  }
}

// ---------- Dialog: Ganti Password ----------

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog({required this.service});

  final AccountService service;

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      // Password tidak di-trim: server juga memakai trim_whitespace=False.
      final message = await widget.service.changePassword(
        oldPassword: _old.text,
        newPassword: _new.text,
        confirmPassword: _confirm.text,
      );
      if (mounted) Navigator.pop(context, message);
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = apiErrorMessage(e);
        });
      }
    }
  }

  Widget _passwordField(
    TextEditingController controller, {
    String? Function(String?)? validator,
  }) => TextFormField(
    controller: controller,
    obscureText: true,
    enableSuggestions: false,
    autocorrect: false,
    style: GoogleFonts.prompt(fontSize: 12),
    decoration: _fieldDecoration(),
    validator:
        validator ?? (value) => (value ?? '').isEmpty ? 'Wajib diisi.' : null,
  );

  @override
  Widget build(BuildContext context) {
    return _FormDialog(
      title: 'Perbarui Password',
      formKey: _formKey,
      submitLabel: 'Perbarui',
      submitting: _submitting,
      error: _error,
      onSubmit: _submit,
      children: [
        _fieldLabel('Password Lama'),
        _passwordField(_old),
        _fieldLabel('Password Baru'),
        _passwordField(_new),
        _fieldLabel('Konfirmasi Password Baru'),
        _passwordField(
          _confirm,
          validator: (value) {
            if ((value ?? '').isEmpty) return 'Wajib diisi.';
            if (value != _new.text) {
              return 'Konfirmasi password baru tidak cocok.';
            }
            return null;
          },
        ),
      ],
    );
  }
}

// ---------- Dialog: Tambah Metode Pembayaran ----------

class _AddPaymentDialog extends StatefulWidget {
  const _AddPaymentDialog({required this.service, required this.providers});

  final AccountService service;
  final Map<String, List<String>> providers;

  @override
  State<_AddPaymentDialog> createState() => _AddPaymentDialogState();
}

class _AddPaymentDialogState extends State<_AddPaymentDialog> {
  static const _typeLabels = {'bank': 'Bank', 'ewallet': 'E-Wallet'};

  final _formKey = GlobalKey<FormState>();
  final _number = TextEditingController();
  String _type = 'bank';
  String? _provider;
  bool _submitting = false;
  String? _error;

  List<String> get _providerOptions => widget.providers[_type] ?? const [];

  @override
  void initState() {
    super.initState();
    final first = _providerOptions;
    _provider = first.isEmpty ? null : first.first;
  }

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final message = await widget.service.addPaymentMethod(
        methodType: _type,
        provider: _provider!,
        accountNumber: _number.text.trim(),
      );
      if (mounted) Navigator.pop(context, message);
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = apiErrorMessage(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _FormDialog(
      title: 'Tambah Metode Pembayaran',
      formKey: _formKey,
      submitLabel: 'Tambah',
      submitting: _submitting,
      error: _error,
      onSubmit: _submit,
      children: [
        _fieldLabel('Jenis'),
        DropdownButtonFormField<String>(
          initialValue: _type,
          style: GoogleFonts.prompt(fontSize: 12, color: AppColors.textDark),
          decoration: _fieldDecoration(),
          items: [
            for (final entry in _typeLabels.entries)
              DropdownMenuItem(value: entry.key, child: Text(entry.value)),
          ],
          onChanged: _submitting
              ? null
              : (value) {
                  if (value == null) return;
                  setState(() {
                    _type = value;
                    final options = _providerOptions;
                    _provider = options.isEmpty ? null : options.first;
                  });
                },
        ),
        _fieldLabel('Nama Bank / E-Wallet'),
        DropdownButtonFormField<String>(
          // Key berganti saat jenis berubah supaya pilihan provider ikut reset.
          key: ValueKey(_type),
          initialValue: _provider,
          style: GoogleFonts.prompt(fontSize: 12, color: AppColors.textDark),
          decoration: _fieldDecoration(),
          items: [
            for (final p in _providerOptions)
              DropdownMenuItem(value: p, child: Text(p)),
          ],
          onChanged: _submitting
              ? null
              : (value) => setState(() => _provider = value),
          validator: (value) => value == null ? 'Pilih provider.' : null,
        ),
        _fieldLabel('Nomor Rekening / HP'),
        TextFormField(
          controller: _number,
          keyboardType: TextInputType.number,
          maxLength: 20,
          style: GoogleFonts.prompt(fontSize: 12),
          decoration: _fieldDecoration(),
          validator: (value) {
            final v = (value ?? '').trim();
            if (!RegExp(r'^\d+$').hasMatch(v)) {
              return 'Nomor hanya boleh berisi angka.';
            }
            if (!_accountNumberPattern.hasMatch(v)) {
              return 'Nomor harus 8 sampai 20 digit.';
            }
            return null;
          },
        ),
      ],
    );
  }
}

// ---------- Dialog: Hapus Akun ----------

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({required this.service, required this.isSeller});

  final AccountService service;
  final bool isSeller;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final message = await widget.service.deleteAccount(_password.text);
      if (mounted) Navigator.pop(context, message);
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = apiErrorMessage(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _FormDialog(
      title: 'Hapus Akun?',
      formKey: _formKey,
      submitLabel: 'Ya, Hapus Akun',
      submitColor: AppColors.darkRed,
      submitting: _submitting,
      error: _error,
      onSubmit: _submit,
      children: [
        Text(
          'Akun beserta '
          '${widget.isSeller ? 'profil toko dan ' : ''}'
          'data rekening/pembayaran akan dihapus permanen dan tidak dapat '
          'dikembalikan. Masukkan password Anda untuk melanjutkan.',
          style: GoogleFonts.prompt(fontSize: 12),
        ),
        _fieldLabel('Password'),
        TextFormField(
          controller: _password,
          obscureText: true,
          enableSuggestions: false,
          autocorrect: false,
          style: GoogleFonts.prompt(fontSize: 12),
          decoration: _fieldDecoration(),
          validator: (value) =>
              (value ?? '').isEmpty ? 'Password wajib diisi.' : null,
        ),
      ],
    );
  }
}
