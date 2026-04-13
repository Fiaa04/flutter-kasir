import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:google_fonts/google_fonts.dart';
import 'package:kasirq/helpers/database_helper.dart';
import 'package:kasirq/models/toko_model.dart';

class PengaturanTokoPage extends StatefulWidget {
  const PengaturanTokoPage({super.key});

  @override
  State<PengaturanTokoPage> createState() => _PengaturanTokoPageState();
}

class _PengaturanTokoPageState extends State<PengaturanTokoPage> {
  final _formKey = GlobalKey<FormState>();
  final _dbHelper = DatabaseHelper();

  final _namaController = TextEditingController();
  final _alamatController = TextEditingController();
  final _teleponController = TextEditingController();
  final _sloganController = TextEditingController();
  final _tiktokController = TextEditingController();
  final _instagramController = TextEditingController();
  final _facebookController = TextEditingController();
  final _webController = TextEditingController();
  final _telegramTokenController = TextEditingController();
  final _telegramChatIdController = TextEditingController();

  String? _logoPath;
  int? _idToko;
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTokoData();
  }

  Future<void> _loadTokoData() async {
    final List<Map<String, dynamic>> data = await _dbHelper.queryAll('TOKO');
    if (data.isNotEmpty) {
      final toko = TokoModel.fromMap(data.first);
      setState(() {
        _idToko = toko.idToko;
        _namaController.text = toko.namaToko ?? '';
        _alamatController.text = toko.alamat ?? '';
        _teleponController.text = toko.telepon ?? '';
        _sloganController.text = toko.slogan ?? '';
        _logoPath = toko.logo;
        _tiktokController.text = toko.tiktok ?? '';
        _instagramController.text = toko.instagram ?? '';
        _facebookController.text = toko.facebook ?? '';
        _webController.text = toko.web ?? '';
        _telegramTokenController.text = toko.telegramToken ?? '';
        _telegramChatIdController.text = toko.telegramChatId ?? '';
      });
    }
    setState(() => _isLoading = false);
  }

  Future<void> _pickLogo(ImageSource source) async {
    final XFile? pickedFile = await _picker.pickImage(source: source);
    if (pickedFile != null) {
      final Directory directory = await getApplicationDocumentsDirectory();
      final String fileName =
          'logo_${DateTime.now().millisecondsSinceEpoch}${path.extension(pickedFile.path)}';
      final String savedPath = path.join(directory.path, fileName);

      await File(pickedFile.path).copy(savedPath);

      setState(() {
        _logoPath = savedPath;
      });
    }
  }

  void _showPickerOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                Icons.camera_alt_rounded,
                color: Color(0xFF6C63FF),
              ),
              title: Text('Ambil dari Kamera', style: GoogleFonts.outfit()),
              onTap: () {
                Navigator.pop(context);
                _pickLogo(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_library_rounded,
                color: Color(0xFFE91E63),
              ),
              title: Text('Pilih dari Galeri', style: GoogleFonts.outfit()),
              onTap: () {
                Navigator.pop(context);
                _pickLogo(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveToko() async {
    if (_formKey.currentState!.validate()) {
      final toko = TokoModel(
        idToko: _idToko,
        namaToko: _namaController.text,
        alamat: _alamatController.text,
        telepon: _teleponController.text,
        slogan: _sloganController.text,
        logo: _logoPath,
        tiktok: _tiktokController.text,
        instagram: _instagramController.text,
        facebook: _facebookController.text,
        web: _webController.text,
        telegramToken: _telegramTokenController.text,
        telegramChatId: _telegramChatIdController.text,
      );

      if (_idToko == null) {
        await _dbHelper.insert('TOKO', toko.toMap());
      } else {
        await _dbHelper.update('TOKO', toko.toMap(), 'id_toko', _idToko!);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pengaturan Toko Berhasil Disimpan!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        title: Text(
          'Pengaturan Toko',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF6C63FF),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Section Logo
                    _buildSectionTitle('Logo Toko'),
                    Center(
                      child: GestureDetector(
                        onTap: _showPickerOptions,
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(60),
                            border: Border.all(
                              color: const Color(0xFF6C63FF).withOpacity(0.1),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: _logoPath != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(60),
                                  child: Image.file(
                                    File(_logoPath!),
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : const Icon(
                                  Icons.add_a_photo_rounded,
                                  size: 40,
                                  color: Color(0xFF6C63FF),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 25),

                    // Profil Dasar
                    _buildSectionTitle('Profil Dasar'),
                    _buildTextField(
                      _namaController,
                      'Nama Toko',
                      Icons.store_rounded,
                    ),
                    const SizedBox(height: 15),
                    _buildTextField(
                      _alamatController,
                      'Alamat',
                      Icons.location_on_rounded,
                      maxLines: 2,
                    ),
                    const SizedBox(height: 15),
                    _buildTextField(
                      _teleponController,
                      'WhatsApp/Telepon',
                      Icons.phone_rounded,
                      isNumber: true,
                    ),
                    const SizedBox(height: 15),
                    _buildTextField(
                      _sloganController,
                      'Slogan Toko',
                      Icons.auto_awesome_rounded,
                    ),
                    const SizedBox(height: 25),

                    // Media Sosial
                    _buildSectionTitle('Media Sosial'),
                    _buildTextField(
                      _tiktokController,
                      'Link TikTok',
                      Icons.alternate_email_rounded,
                    ),
                    const SizedBox(height: 15),
                    _buildTextField(
                      _instagramController,
                      'Link Instagram',
                      Icons.camera_alt_rounded,
                    ),
                    const SizedBox(height: 15),
                    _buildTextField(
                      _facebookController,
                      'Link Facebook',
                      Icons.facebook_rounded,
                    ),
                    const SizedBox(height: 15),
                    _buildTextField(
                      _webController,
                      'Website',
                      Icons.language_rounded,
                    ),
                    const SizedBox(height: 25),

                    // Telegram
                    _buildSectionTitle('Integrasi Telegram'),
                    _buildTextField(
                      _telegramTokenController,
                      'Bot Token Telegram',
                      Icons.token_rounded,
                    ),
                    const SizedBox(height: 15),
                    _buildTextField(
                      _telegramChatIdController,
                      'Chat ID Telegram',
                      Icons.chat_bubble_rounded,
                    ),
                    const SizedBox(height: 35),

                    // Save Button
                    ElevatedButton(
                      onPressed: _saveToko,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6C63FF),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'Simpan Pengaturan',
                        style: GoogleFonts.outfit(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: GoogleFonts.outfit(
          fontWeight: FontWeight.bold,
          fontSize: 16,
          color: const Color(0xFF6C63FF),
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    int maxLines = 1,
    bool isNumber = false,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.grey[400]),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
      ),
      style: GoogleFonts.outfit(fontSize: 14),
    );
  }
}
