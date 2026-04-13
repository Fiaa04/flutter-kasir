import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:kasirq/helpers/database_helper.dart';
import 'package:kasirq/pages/riwayat_detail_page.dart';

class RiwayatPage extends StatefulWidget {
  const RiwayatPage({super.key});

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  final _dbHelper = DatabaseHelper();
  final _currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  final _dateFormat = DateFormat('dd MMM yyyy, HH:mm');
  
  List<Map<String, dynamic>> _riwayatList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRiwayat();
  }

  Future<void> _loadRiwayat() async {
    setState(() => _isLoading = true);
    final data = await _dbHelper.getRiwayatTransaksi();
    setState(() {
      _riwayatList = data;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        title: Text('Riwayat Transaksi', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF6C63FF),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadRiwayat,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _riwayatList.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.history_rounded, size: 80, color: Colors.grey),
                      const SizedBox(height: 16),
                      Text('Belum ada transaksi', style: GoogleFonts.outfit(color: Colors.grey, fontSize: 18)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _riwayatList.length,
                  itemBuilder: (context, index) {
                    final trx = _riwayatList[index];
                    final bool isBatal = trx['status'] == 'BATAL';
                    final DateTime tgl = DateTime.parse(trx['tgl_transaksi']);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      elevation: 0,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        title: Row(
                          children: [
                            Text(
                              trx['nomor_transaksi'] ?? '-',
                              style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(width: 8),
                            if (isBatal)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.red.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text('BATAL', style: GoogleFonts.outfit(color: Colors.red, fontSize: 10, fontWeight: FontWeight.bold)),
                              ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(_dateFormat.format(tgl), style: GoogleFonts.outfit(color: Colors.grey, fontSize: 12)),
                            const SizedBox(height: 4),
                            Text(
                              _currencyFormat.format(trx['total_harga'] ?? 0),
                              style: GoogleFonts.outfit(
                                color: isBatal ? Colors.grey : const Color(0xFFE91E63),
                                fontWeight: FontWeight.w600,
                                decoration: isBatal ? TextDecoration.lineThrough : null,
                              ),
                            ),
                          ],
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.arrow_forward_ios_rounded, size: 20, color: Color(0xFF6C63FF)),
                          onPressed: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => RiwayatDetailPage(trx: trx),
                              ),
                            );
                            if (result == true) _loadRiwayat();
                          },
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
