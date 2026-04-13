import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:kasirq/helpers/database_helper.dart';
import 'package:kasirq/models/barang_model.dart';
import 'package:kasirq/pages/barang_form_page.dart';
import 'package:kasirq/widgets/image_viewer.dart';

class BarangListPage extends StatefulWidget {
  const BarangListPage({super.key});

  @override
  State<BarangListPage> createState() => _BarangListPageState();
}

class _BarangListPageState extends State<BarangListPage> {
  final _dbHelper = DatabaseHelper();
  final _currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  
  List<BarangModel> _barangList = [];
  int _totalJenis = 0;
  int _totalStok = 0;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    // Load Stats
    final stats = await _dbHelper.getBarangStats();
    
    // Load List (Search or All)
    List<Map<String, dynamic>> result;
    if (_searchQuery.isEmpty) {
      result = await _dbHelper.queryAll('BARANG');
    } else {
      result = await _dbHelper.searchBarang(_searchQuery);
    }

    if (mounted) {
      setState(() {
        _totalJenis = stats['total_jenis']!;
        _totalStok = stats['total_stok']!;
        _barangList = result.map((m) => BarangModel.fromMap(m)).toList();
      });
    }
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
    });
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        title: Text('Data Barang', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF6C63FF),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Header Stats
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                _buildStatCard('Total Jenis', '$_totalJenis', const Color(0xFF6C63FF), Icons.category_rounded),
                const SizedBox(width: 16),
                _buildStatCard('Total Stok', '$_totalStok', const Color(0xFF4CAF50), Icons.inventory_2_rounded),
              ],
            ),
          ),

          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: TextField(
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Cari barang atau barcode...',
                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF6C63FF)),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide(color: Colors.grey[200]!),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide(color: Colors.grey[200]!),
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Grid List
          Expanded(
            child: _barangList.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.inventory_2_outlined, size: 80, color: Colors.grey),
                        const SizedBox(height: 16),
                        Text(
                          'Barang tidak ditemukan',
                          style: GoogleFonts.outfit(color: Colors.grey, fontSize: 18),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 0.75,
                    ),
                    itemCount: _barangList.length,
                    itemBuilder: (context, index) {
                      final item = _barangList[index];
                      return _buildBarangCard(item);
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const BarangFormPage()),
          );
          if (result == true) _loadData();
        },
        backgroundColor: const Color(0xFF6C63FF),
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 8),
            Text(title, style: GoogleFonts.outfit(color: color, fontSize: 14)),
            Text(
              value,
              style: GoogleFonts.outfit(color: color, fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarangCard(BarangModel item) {
    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => BarangFormPage(barang: item)),
        );
        if (result == true) _loadData();
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image with Zoom feature
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                child: item.foto != null
                    ? GestureDetector(
                        onTap: () => ImageViewer.show(context, item.foto!, title: item.namaBarang ?? 'Foto'),
                        child: Image.file(
                          File(item.foto!),
                          fit: BoxFit.cover,
                        ),
                      )
                    : Container(
                        color: Colors.grey[200],
                        child: const Icon(Icons.image_not_supported_rounded, size: 50, color: Colors.grey),
                      ),
              ),
            ),
            
            // Details
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.namaBarang ?? 'No Name',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _currencyFormat.format(item.hargaJual ?? 0),
                    style: GoogleFonts.outfit(color: const Color(0xFFE91E63), fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Stok: ${item.stok}',
                        style: GoogleFonts.outfit(color: Colors.grey[600], fontSize: 13),
                      ),
                      const Icon(Icons.edit_rounded, size: 16, color: Color(0xFF6C63FF)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
