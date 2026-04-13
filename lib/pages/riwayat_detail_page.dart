import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:kasirq/helpers/database_helper.dart';

class RiwayatDetailPage extends StatefulWidget {
  final Map<String, dynamic> trx;

  const RiwayatDetailPage({super.key, required this.trx});

  @override
  State<RiwayatDetailPage> createState() => _RiwayatDetailPageState();
}

class _RiwayatDetailPageState extends State<RiwayatDetailPage> {
  final _dbHelper = DatabaseHelper();
  final _currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  final _dateFormat = DateFormat('dd MMM yyyy, HH:mm');
  
  List<Map<String, dynamic>> _details = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    setState(() => _isLoading = true);
    final data = await _dbHelper.getDetailTransaksiWithBarang(widget.trx['id_transaksi']);
    setState(() {
      _details = data;
      _isLoading = false;
    });
  }

  Future<void> _confirmBatal() async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Batalkan Transaksi?', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        content: Text('Status akan menjadi BATAL dan stok barang akan dikembalikan.', style: GoogleFonts.outfit()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('TIDAK')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('YA, BATALKAN')),
        ],
      ),
    );

    if (confirm == true) {
      final bool success = await _dbHelper.batalTransaksi(widget.trx['id_transaksi']);
      if (success) {
        if (mounted) Navigator.pop(context, true);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Gagal membatalkan transaksi!'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isBatal = widget.trx['status'] == 'BATAL';
    final DateTime tgl = DateTime.parse(widget.trx['tgl_transaksi']);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        title: Text('Detail Transaksi', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF6C63FF),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header Info
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        _buildHeaderInfo('ID Transaksi', widget.trx['nomor_transaksi'] ?? '-'),
                        _buildHeaderInfo('Tanggal', _dateFormat.format(tgl)),
                        _buildHeaderInfo('Kasir', widget.trx['nama_kasir'] ?? 'Unknown'),
                        const Divider(height: 30),
                        _buildHeaderInfo('Total Harga', _currencyFormat.format(widget.trx['total_harga'] ?? 0), isBold: true, color: const Color(0xFFE91E63)),
                        _buildHeaderInfo('Bayar', _currencyFormat.format(widget.trx['bayar'] ?? 0)),
                        _buildHeaderInfo('Kembalian', _currencyFormat.format(widget.trx['kembalian'] ?? 0)),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: isBatal ? Colors.red.withOpacity(0.1) : Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            widget.trx['status'] ?? '-',
                            style: GoogleFonts.outfit(
                              color: isBatal ? Colors.red : Colors.green,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Items List
                  Text('Daftar Barang', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 10),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _details.length,
                    itemBuilder: (context, index) {
                      final item = _details[index];
                      return Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text(item['nama_barang'] ?? 'Unknown Item', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                          subtitle: Text('${_currencyFormat.format(item['harga_at_time'])} x ${item['jumlah']}'),
                          trailing: Text(
                            _currencyFormat.format(item['subtotal'] ?? 0),
                            style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 30),
                  
                  // Batal Button
                  if (!isBatal)
                    ElevatedButton(
                      onPressed: _confirmBatal,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                      child: Text('BATALKAN TRANSAKSI', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildHeaderInfo(String label, String value, {bool isBold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.outfit(color: Colors.grey, fontSize: 14)),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontSize: 14,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
