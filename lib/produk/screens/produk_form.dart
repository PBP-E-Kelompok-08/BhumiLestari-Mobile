import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:bhumilestari_mobile/services/api_exception.dart';
import 'package:bhumilestari_mobile/produk/services/product_api.dart';
import 'package:bhumilestari_mobile/produk/widgets/produk_form_widget.dart';

class ProdukFormPage extends StatefulWidget {
  final Map<String, dynamic>? product;

  const ProdukFormPage({super.key, this.product});

  @override
  State<ProdukFormPage> createState() => _ProdukFormPageState();
}

class _ProdukFormPageState extends State<ProdukFormPage> {
  final _productApi = ProductApi();
  final _formKey = GlobalKey<FormState>();

  final _namaController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _stokController = TextEditingController();
  final _hargaController = TextEditingController();
  final _diskonController = TextEditingController();

  String? _kategori;
  PlatformFile? _foto;
  PlatformFile? _sertifikat;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();

    final p = widget.product;
    if (p != null) {
      _namaController.text = '${p['name'] ?? ''}';
      _deskripsiController.text = '${p['description'] ?? ''}';
      _stokController.text = '${p['stock'] ?? ''}';
      _hargaController.text = '${p['price'] ?? ''}';
      _diskonController.text = '${p['discount'] ?? 0}';
      if (daftarKategori.containsKey(p['category'])) {
        _kategori = p['category'];
      }
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _deskripsiController.dispose();
    _stokController.dispose();
    _hargaController.dispose();
    _diskonController.dispose();
    super.dispose();
  }

  int get _hargaAkhir {
    final harga = int.tryParse(_hargaController.text) ?? 0;
    final diskon = int.tryParse(_diskonController.text) ?? 0;
    return (harga * (100 - diskon) / 100).round();
  }

  // Teks pada tombol pilih file
  String get _teksSertifikat {
    if (_sertifikat != null) return _sertifikat!.name;
    if (_isEdit) return 'Ganti sertifikat (opsional)';
    return 'Pilih sertifikat (pdf/jpg/png)';
  }

  String get _teksFoto {
    if (_foto != null) return _foto!.name;
    if (_isEdit) return 'Ganti foto (opsional)';
    return 'Pilih foto (jpg/png)';
  }

  void _tampilPesan(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  Future<PlatformFile?> _pilihFile(List<String> ekstensi) async {
    final hasil = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ekstensi,
    );
    if (hasil.isEmpty) return null;

    final file = hasil.first;
    final ukuran = await file.length() ?? 0;
    if (ukuran > 5 * 1024 * 1024) {
      _tampilPesan('Ukuran file maksimal 5 MB');
      return null;
    }
    return file;
  }

  Future<void> _pilihFoto() async {
    final file = await _pilihFile(['jpg', 'jpeg', 'png']);
    if (file != null) {
      setState(() => _foto = file);
    }
  }

  Future<void> _pilihSertifikat() async {
    final file = await _pilihFile(['pdf', 'jpg', 'jpeg', 'png']);
    if (file != null) {
      setState(() => _sertifikat = file);
    }
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_isEdit && (_foto == null || _sertifikat == null)) {
      _tampilPesan('Foto dan sertifikat produk wajib diunggah!');
      return;
    }

    final files = <http.MultipartFile>[];
    if (_foto != null) {
      files.add(
        http.MultipartFile.fromBytes(
          'image',
          await _foto!.readAsBytes(),
          filename: _foto!.name,
          contentType: tipeFile(_foto!.name),
        ),
      );
    }
    if (_sertifikat != null) {
      files.add(
        http.MultipartFile.fromBytes(
          'verification_document',
          await _sertifikat!.readAsBytes(),
          filename: _sertifikat!.name,
          contentType: tipeFile(_sertifikat!.name),
        ),
      );
    }

    final diskon = _diskonController.text.trim();
    final bahan = '${widget.product?['materials'] ?? ''}'.trim();
    final asal = '${widget.product?['origin'] ?? ''}'.trim();

    try {
      await _productApi.saveProduct(
        id: _isEdit ? '${widget.product!['id']}' : null,
        fields: {
          'name': _namaController.text.trim(),
          'description': _deskripsiController.text.trim(),
          'category': _kategori!,
          'materials': bahan.isEmpty ? '-' : bahan,
          'origin': asal.isEmpty ? '-' : asal,
          'price': _hargaController.text.trim(),
          'stock': _stokController.text.trim(),
          'discount': diskon.isEmpty ? '0' : diskon,
        },
        files: files,
      );

      if (!mounted) return;
      if (_isEdit) {
        _tampilPesan('Produk berhasil diperbarui!');
      } else {
        _tampilPesan('Produk berhasil ditambahkan!');
      }
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        _tampilPesan('Sesi berakhir. Silakan login kembali.');
      } else {
        _tampilPesan('Gagal (${e.statusCode}): ${e.message}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8F0D0),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            children: [
              Text(
                'Tambah/Update Produk Toko Anda',
                style: GoogleFonts.changa(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF2F4538),
                ),
              ),

              // Nama produk
              formLabel('Nama Produk'),
              TextFormField(
                controller: _namaController,
                style: GoogleFonts.prompt(fontSize: 13),
                decoration: formDekorasi('Masukkan nama produk Anda'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama produk tidak boleh kosong!';
                  }
                  return null;
                },
              ),

              // Deskripsi produk
              formLabel('Deskripsi Produk'),
              TextFormField(
                controller: _deskripsiController,
                maxLines: 8,
                style: GoogleFonts.prompt(fontSize: 13),
                decoration: formDekorasi('Masukkan deskripsi produk Anda'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Deskripsi produk tidak boleh kosong!';
                  }
                  return null;
                },
              ),

              // Kategori
              formLabel('Kategori'),
              DropdownButtonFormField<String>(
                initialValue: _kategori,
                style: GoogleFonts.prompt(fontSize: 13, color: Colors.black),
                decoration: formDekorasi('Pilih Kategori'),
                items: daftarKategori.entries.map((e) {
                  return DropdownMenuItem(value: e.key, child: Text(e.value));
                }).toList(),
                onChanged: (value) => setState(() => _kategori = value),
                validator: (value) {
                  if (value == null) return 'Kategori harus dipilih!';
                  return null;
                },
              ),

              // Stok
              formLabel('Stok'),
              TextFormField(
                controller: _stokController,
                keyboardType: TextInputType.number,
                style: GoogleFonts.prompt(fontSize: 13),
                decoration: formDekorasi('Contoh: 0'),
                validator: (value) {
                  final angka = int.tryParse(value ?? '');
                  if (angka == null || angka < 0) {
                    return 'Stok harus berupa angka >= 0';
                  }
                  return null;
                },
              ),

              // Harga
              formLabel('Harga'),
              TextFormField(
                controller: _hargaController,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                style: GoogleFonts.prompt(fontSize: 13),
                decoration: formDekorasi('Contoh: 10000'),
                validator: (value) {
                  final angka = int.tryParse(value ?? '');
                  if (angka == null || angka < 0) {
                    return 'Harga harus berupa angka >= 0';
                  }
                  return null;
                },
              ),

              // Diskon
              formLabel('Diskon (Opsional)'),
              TextFormField(
                controller: _diskonController,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                style: GoogleFonts.prompt(fontSize: 13),
                decoration: formDekorasi('Contoh: 0'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return null;
                  final angka = int.tryParse(value);
                  if (angka == null || angka < 0 || angka > 100) {
                    return 'Diskon harus antara 0 - 100';
                  }
                  return null;
                },
              ),

              // Harga akhir
              formLabel('Harga Akhir'),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                color: Colors.grey[300],
                child: Text(
                  'Rp. $_hargaAkhir',
                  style: GoogleFonts.prompt(fontSize: 13),
                ),
              ),

              // Upload sertifikat
              formLabel('Sertifikat Produk'),
              FileButton(
                icon: Icons.upload_file,
                teks: _teksSertifikat,
                onPressed: _pilihSertifikat,
              ),

              // Upload foto
              formLabel('Foto Produk'),
              FileButton(
                icon: Icons.image,
                teks: _teksFoto,
                onPressed: _pilihFoto,
              ),

              // Tombol
              const SizedBox(height: 24),
              Row(
                children: [
                  ElevatedButton(
                    onPressed: _simpan,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4A6355),
                      foregroundColor: Colors.white,
                      shape: const RoundedRectangleBorder(),
                    ),
                    child: Text(
                      _isEdit ? 'Perbarui' : 'Simpan',
                      style: GoogleFonts.prompt(fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey,
                      foregroundColor: Colors.white,
                      shape: const RoundedRectangleBorder(),
                    ),
                    child: Text(
                      'Batal',
                      style: GoogleFonts.prompt(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
