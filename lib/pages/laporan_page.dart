import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:kasirq/helpers/database_helper.dart';

class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key});

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  final _dbHelper = DatabaseHelper();
  final _currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  
  String _filterType = 'Hari Ini'; // 'Hari Ini', 'Bulan Ini', 'Kustom'
  DateTimeRange? _selectedDateRange;
  
  Map<String, dynamic> _stats = {
    'omset': 0,
    'total_trx': 0,
    'total_item': 0,
    'modal': 0,
    'profit': 0,
  };
  List<Map<String, dynamic>> _topProducts = [];
  List<Map<String, dynamic>> _categorySales = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _setInitialFilter();
    _loadData();
  }

  void _setInitialFilter() {
    final now = DateTime.now();
    _selectedDateRange = DateTimeRange(
      start: DateTime(now.year, now.month, now.day, 0, 0, 0),
      end: DateTime(now.year, now.month, now.day, 23, 59, 59),
    );
  }

  Future<void> _updateFilter(String type) async {
    setState(() {
      _filterType = type;
      _isLoading = true;
    });

    final now = DateTime.now();
    if (type == 'Hari Ini') {
      _selectedDateRange = DateTimeRange(
        start: DateTime(now.year, now.month, now.day, 0, 0, 0),
        end: DateTime(now.year, now.month, now.day, 23, 59, 59),
      );
    } else if (type == 'Bulan Ini') {
      _selectedDateRange = DateTimeRange(
        start: DateTime(now.year, now.month, 1, 0, 0, 0),
        end: DateTime(now.year, now.month + 1, 0, 23, 59, 59),
      );
    } else if (type == 'Kustom') {
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime(2030),
        initialDateRange: _selectedDateRange,
        builder: (context, child) {
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: const ColorScheme.light(
                primary: Color(0xFF6C63FF),
                onPrimary: Colors.white,
                onSurface: Color(0xFF333333),
              ),
            ),
            child: child!,
          );
        },
      );
      if (picked != null) {
        _selectedDateRange = DateTimeRange(
          start: DateTime(picked.start.year, picked.start.month, picked.start.day, 0, 0, 0),
          end: DateTime(picked.end.year, picked.end.month, picked.end.day, 23, 59, 59),
        );
      } else {
        // If canceled, revert to previous or default
        setState(() => _isLoading = false);
        return;
      }
    }
    
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    final stats = await _dbHelper.getLaporanRingkasan(
      start: _selectedDateRange?.start,
      end: _selectedDateRange?.end,
    );
    final topProducts = await _dbHelper.getProdukTerlaris(
      start: _selectedDateRange?.start,
      end: _selectedDateRange?.end,
    );
    final categorySales = await _dbHelper.getPenjualanPerKategori(
      start: _selectedDateRange?.start,
      end: _selectedDateRange?.end,
    );
    
    setState(() {
      _stats = stats;
      _topProducts = topProducts;
      _categorySales = categorySales;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        title: Text('Laporan Dashboard', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF6C63FF),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Filter Section
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  _buildFilterChip('Hari Ini'),
                  const SizedBox(width: 10),
                  _buildFilterChip('Bulan Ini'),
                  const SizedBox(width: 10),
                  _buildFilterChip('Kustom'),
                ],
              ),
            ),
          ),
          
          if (_selectedDateRange != null)
            Container(
              color: Colors.white,
              padding: const EdgeInsets.only(bottom: 10, left: 20, right: 20),
              child: Row(
                children: [
                  const Icon(Icons.date_range_rounded, size: 16, color: Colors.grey),
                  const SizedBox(width: 8),
                  Text(
                    '${DateFormat('dd MMM yyyy').format(_selectedDateRange!.start)} - ${DateFormat('dd MMM yyyy').format(_selectedDateRange!.end)}',
                    style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Stats Grid (4 items)
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 15,
                          mainAxisSpacing: 15,
                          childAspectRatio: 1.3,
                          children: [
                            _buildStatCard('Total Omset', _currencyFormat.format(_stats['omset']), const Color(0xFF6C63FF), Icons.monetization_on_rounded),
                            _buildStatCard('Total Profit', _currencyFormat.format(_stats['profit']), const Color(0xFF4CAF50), Icons.trending_up_rounded),
                            _buildStatCard('Total Transaksi', '${_stats['total_trx']}', const Color(0xFFFF9800), Icons.shopping_cart_rounded),
                            _buildStatCard('Total Modal', _currencyFormat.format(_stats['modal']), const Color(0xFF607D8B), Icons.account_balance_wallet_rounded),
                          ],
                        ),
                        
                        const SizedBox(height: 30),
                        
                        // Penjualan per Kategori
                        Text('Penjualan per Kategori', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 15),
                        _categorySales.isEmpty
                            ? _buildEmptyState()
                            : _buildCategoryList(),
                        
                        const SizedBox(height: 30),
                        
                        // Barang Paling Laris
                        Text('Barang Paling Laris', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 15),
                        _topProducts.isEmpty
                            ? _buildEmptyState()
                            : _buildTopProductsList(),
                        
                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    bool isSelected = _filterType == label;
    return GestureDetector(
      onTap: () => _updateFilter(label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF6C63FF) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? const Color(0xFF6C63FF) : Colors.grey[300]!),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: isSelected ? Colors.white : Colors.grey[600],
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: color.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
        border: Border.all(color: color.withOpacity(0.1), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 24),
              Text(title, style: GoogleFonts.outfit(color: Colors.grey, fontSize: 11)),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: GoogleFonts.outfit(color: color, fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryList() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _categorySales.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final item = _categorySales[index];
          return ListTile(
            title: Text(item['kategori'] ?? 'Tanpa Kategori', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
            trailing: Text(
              _currencyFormat.format(item['total_omset'] ?? 0),
              style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: const Color(0xFF6C63FF)),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTopProductsList() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _topProducts.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final item = _topProducts[index];
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: const Color(0xFF6C63FF).withOpacity(0.1),
              child: Text('${index + 1}', style: GoogleFonts.outfit(color: const Color(0xFF6C63FF), fontWeight: FontWeight.bold)),
            ),
            title: Text(item['nama_barang'] ?? '-', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
            trailing: Text(
              '${item['terjual']} pcs',
              style: GoogleFonts.outfit(color: Colors.green, fontWeight: FontWeight.bold),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          const Icon(Icons.analytics_outlined, size: 50, color: Colors.grey),
          const SizedBox(height: 10),
          Text('Belum ada data', style: GoogleFonts.outfit(color: Colors.grey)),
        ],
      ),
    );
  }
}
