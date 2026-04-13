import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:google_fonts/google_fonts.dart';
import 'package:kasirq/helpers/database_helper.dart';
import 'package:kasirq/models/barang_model.dart';

class BarangFormPage extends StatefulWidget {
  final BarangModel? barang;

  const BarangFormPage({super.key, this.barang});

  @override
  State<BarangFormPage> createState() => _BarangFormPageState();
}

class _BarangFormPageState extends State<BarangFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _dbHelper = DatabaseHelper();
  
  late TextEditingController _barcodeController;
  late TextEditingController _namaController;
  late TextEditingController _hargaBeliController;
  late TextEditingController _hargaJualController;
  late TextEditingController _stokController;
  late TextEditingController _kategoriController;
  
  String? _imagePath;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _barcodeController = TextEditingController(text: widget.barang?.kodeBarcode);
    _namaController = TextEditingController(text: widget.barang?.namaBarang);
    _hargaBeliController = TextEditingController(text: widget.barang?.hargaBeli?.toString());
    _hargaJualController = TextEditingController(text: widget.barang?.hargaJual?.toString());
    _stokController = TextEditingController(text: widget.barang?.stok?.toString());
    _kategoriController = TextEditingController(text: widget.barang?.kategori);
    _imagePath = widget.barang?.foto;
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _namaController.dispose();
    _hargaBeliController.dispose();
    _hargaJualController.dispose();
    _stokController.dispose();
    _kategoriController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? pickedFile = await _picker.pickImage(source: source);
    if (pickedFile != null) {
      // Save image to permanent storage
      final Directory directory = await getApplicationDocumentsDirectory();
      final String fileName = path.basename(pickedFile.path);
      final String savedPath = path.join(directory.path, fileName);
      
      // Copy the file
      await File(pickedFile.path).copy(savedPath);
      
      setState(() {
        _imagePath = savedPath;
      });
    }
  }

  void _showPickerOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: Color(0xFF6C63FF)),
                title: Text('Ambil dari Kamera', style: GoogleFonts.outfit()),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: Color(0xFFE91E63)),
                title: Text('Pilih dari Galeri', style: GoogleFonts.outfit()),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _saveBarang() async {
    if (_formKey.currentState!.validate()) {
      final barang = BarangModel(
        idBarang: widget.barang?.idBarang,
        kodeBarcode: _barcodeController.text,
        namaBarang: _namaController.text,
        hargaBeli: int.tryParse(_hargaBeliController.text) ?? 0,
        hargaJual: int.tryParse(_hargaJualController.text) ?? 0,
        stok: int.tryParse(_stokController.text) ?? 0,
        foto: _imagePath,
        kategori: _kategoriController.text,
      );

      if (widget.barang == null) {
        await _dbHelper.insert('BARANG', barang.toMap());
      } else {
        await _dbHelper.update('BARANG', barang.toMap(), 'id_barang', barang.idBarang!);
      }

      if (mounted) Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.barang == null ? 'Tambah Barang' : 'Edit Barang',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: const Color(0xFF6C63FF),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Image Section
              Center(
                child: GestureDetector(
                  onTap: _showPickerOptions,
                  child: Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: _imagePath != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: Image.file(
                              File(_imagePath!),
                              fit: BoxFit.cover,
                            ),
                          )
                        : const Icon(Icons.add_a_photo_rounded, size: 50, color: Colors.grey),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              
              // Form Fields
              _buildTextField(_barcodeController, 'Kode Barcode', Icons.qr_code_rounded),
              const SizedBox(height: 16),
              _buildTextField(_namaController, 'Nama Barang', Icons.shopping_bag_rounded),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _buildTextField(_hargaBeliController, 'Harga Beli', Icons.input_rounded, isNumber: true)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildTextField(_hargaJualController, 'Harga Jual', Icons.sell_rounded, isNumber: true)),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _buildTextField(_stokController, 'Stok', Icons.inventory_rounded, isNumber: true)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildTextField(_kategoriController, 'Kategori', Icons.category_rounded)),
                ],
              ),
              const SizedBox(height: 30),
              
              // Save Button
              ElevatedButton(
                onPressed: _saveBarang,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6C63FF),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  elevation: 0,
                ),
                child: Text(
                  'Simpan Barang',
                  style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {bool isNumber = false}) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF6C63FF)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Harap isi $label';
        if (isNumber && int.tryParse(value) == null) return 'Harap isi dengan angka';
        return null;
      },
    );
  }
}
