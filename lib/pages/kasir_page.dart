import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:kasirq/helpers/database_helper.dart';
import 'package:kasirq/models/barang_model.dart';

class KasirPage extends StatefulWidget {
  const KasirPage({super.key});

  @override
  State<KasirPage> createState() => _KasirPageState();
}

class _KasirPageState extends State<KasirPage> {
  final _dbHelper = DatabaseHelper();
  final _currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  
  List<BarangModel> _barangList = [];
  String _searchQuery = '';
  
  // Cart state: {id_barang: {jumlah: int, harga: int, nama: String}}
  final Map<int, Map<String, dynamic>> _cart = {};

  @override
  void initState() {
    super.initState();
    _loadBarang();
  }

  Future<void> _loadBarang() async {
    List<Map<String, dynamic>> result;
    if (_searchQuery.isEmpty) {
      result = await _dbHelper.queryAll('BARANG');
    } else {
      result = await _dbHelper.searchBarang(_searchQuery);
    }

    if (mounted) {
      setState(() {
        _barangList = result.map((m) => BarangModel.fromMap(m)).toList();
      });
    }
  }

  void _addToCart(BarangModel barang) {
    if (barang.stok != null && barang.stok! <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Stok barang habis!'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() {
      if (_cart.containsKey(barang.idBarang)) {
        _cart[barang.idBarang!]!['jumlah']++;
      } else {
        _cart[barang.idBarang!] = {
          'id_barang': barang.idBarang,
          'nama': barang.namaBarang,
          'harga': barang.hargaJual,
          'jumlah': 1,
        };
      }
    });
  }

  int get _totalItems => _cart.values.fold(0, (sum, item) => sum + (item['jumlah'] as int));
  int get _totalBayar => _cart.values.fold(0, (sum, item) => sum + ((item['harga'] as int) * (item['jumlah'] as int)));

  void _showCartDetails() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.all(20),
              constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Detail Keranjang', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
                  const Divider(),
                  _cart.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('Keranjang kosong'),
                        )
                      : Flexible(
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: _cart.length,
                            itemBuilder: (context, index) {
                              final id = _cart.keys.elementAt(index);
                              final item = _cart[id]!;
                              return ListTile(
                                leading: const Icon(Icons.shopping_bag_rounded, color: Color(0xFF6C63FF)),
                                title: Text(item['nama'], style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                                subtitle: Text('${_currencyFormat.format(item['harga'])} x ${item['jumlah']}'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.remove_circle_outline_rounded, color: Colors.red),
                                      onPressed: () {
                                        setState(() {
                                          if (item['jumlah'] > 1) {
                                            item['jumlah']--;
                                          } else {
                                            _cart.remove(id);
                                          }
                                        });
                                        setModalState(() {});
                                      },
                                    ),
                                    Text('${item['jumlah']}', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                                    IconButton(
                                      icon: const Icon(Icons.add_circle_outline_rounded, color: Colors.green),
                                      onPressed: () {
                                        setState(() {
                                          item['jumlah']++;
                                        });
                                        setModalState(() {});
                                      },
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total:', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
                        Text(_currencyFormat.format(_totalBayar),
                            style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red)),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _cart.isEmpty ? null : () => _showPaymentDialog(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6C63FF),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                      child: Text('BAYAR', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showPaymentDialog() {
    Navigator.pop(context); // Close cart detail bottom sheet
    final TextEditingController bayarController = TextEditingController(text: _totalBayar.toString());
    int kembalian = 0;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(builder: (context, setDialogState) {
          int bayar = int.tryParse(bayarController.text) ?? 0;
          kembalian = bayar - _totalBayar;

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text('Pembayaran', textAlign: TextAlign.center, style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Total Belanja:', style: GoogleFonts.outfit(color: Colors.grey)),
                Text(_currencyFormat.format(_totalBayar),
                    style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF6C63FF))),
                const SizedBox(height: 20),
                TextField(
                  controller: bayarController,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  onChanged: (value) => setDialogState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Uang Bayar',
                    prefixText: 'Rp ',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Kembalian:', style: GoogleFonts.outfit()),
                    Text(_currencyFormat.format(kembalian),
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: kembalian < 0 ? Colors.red : Colors.green)),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: Text('Batal', style: GoogleFonts.outfit())),
              ElevatedButton(
                onPressed: kembalian < 0
                    ? null
                    : () async {
                        await _processPayment(bayar, kembalian);
                        if (mounted) Navigator.pop(context);
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6C63FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text('Simpan Transaksi', style: GoogleFonts.outfit()),
              ),
            ],
          );
        });
      },
    );
  }

  Future<void> _processPayment(int bayar, int kembalian) async {
    // Generate transaction list for DB
    List<Map<String, dynamic>> items = _cart.values.map((item) {
      return {
        'id_barang': item['id_barang'],
        'jumlah': item['jumlah'],
        'harga_at_time': item['harga'],
        'subtotal': item['harga'] * item['jumlah'],
      };
    }).toList();

    String nomorTrx = 'TRX-${DateTime.now().millisecondsSinceEpoch}';
    
    // Simpan ke DB
    bool success = await _dbHelper.saveTransaksi(
      nomorTransaksi: nomorTrx,
      idToko: 1, // Default ID Toko
      idKasir: 1, // Default ID User
      totalHarga: _totalBayar,
      bayar: bayar,
      kembalian: kembalian,
      items: items,
    );

    if (success) {
      setState(() {
        _cart.clear();
      });
      _loadBarang(); // Reload stock
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaksi Berhasil Disimpan!'), backgroundColor: Colors.green),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menyimpan transaksi!'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        title: Text('Kasir', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF6C63FF),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _loadBarang(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              onChanged: (value) {
                setState(() => _searchQuery = value);
                _loadBarang();
              },
              decoration: InputDecoration(
                hintText: 'Cari barang atau barcode...',
                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF6C63FF)),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
              ),
            ),
          ),

          // Grid Katalog
          Expanded(
            child: _barangList.isEmpty
                ? const Center(child: Text('Katalog kosong'))
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: _barangList.length,
                    itemBuilder: (context, index) {
                      final item = _barangList[index];
                      return _buildProductCard(item);
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: _totalItems > 0
          ? Container(
              padding: const EdgeInsets.only(left: 20, right: 20, bottom: 30, top: 15),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
              ),
              child: GestureDetector(
                onTap: _showCartDetails,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6C63FF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.shopping_cart_rounded, color: Colors.white),
                      const SizedBox(width: 12),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('$_totalItems Items', style: GoogleFonts.outfit(color: Colors.white70, fontSize: 12)),
                          Text(_currencyFormat.format(_totalBayar),
                              style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const Spacer(),
                      Text('Lihat Keranjang', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
                      const Icon(Icons.keyboard_arrow_up_rounded, color: Colors.white),
                    ],
                  ),
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildProductCard(BarangModel item) {
    return GestureDetector(
      onTap: () => _addToCart(item),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                    child: item.foto != null
                        ? Image.file(File(item.foto!), fit: BoxFit.cover)
                        : Container(color: Colors.grey[100], child: const Icon(Icons.image_not_supported_rounded, color: Colors.grey, size: 50)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.namaBarang ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                      Text(_currencyFormat.format(item.hargaJual),
                          style: GoogleFonts.outfit(color: const Color(0xFFE91E63), fontSize: 13, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            ),
            if (item.idBarang != null && _cart.containsKey(item.idBarang))
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFF6C63FF), borderRadius: BorderRadius.circular(20)),
                  child: Text('${_cart[item.idBarang]!['jumlah']}',
                      style: GoogleFonts.outfit(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
