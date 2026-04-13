import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'kasir_pro.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future _onCreate(Database db, int version) async {
    // Tabel Profil Toko
    await db.execute('''
      CREATE TABLE TOKO (
        id_toko INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_toko TEXT,
        alamat TEXT,
        telepon TEXT,
        slogan TEXT,
        logo TEXT,
        tiktok TEXT,
        instagram TEXT,
        facebook TEXT,
        web TEXT,
        telegram_token TEXT,
        telegram_chat_id TEXT
      )
    ''');

    // Tabel Pengguna
    await db.execute('''
      CREATE TABLE USER (
        id_user INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_user TEXT,
        username TEXT UNIQUE,
        password TEXT,
        role TEXT
      )
    ''');

    // Tabel Master Barang
    await db.execute('''
      CREATE TABLE BARANG (
        id_barang INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_barcode TEXT,
        nama_barang TEXT,
        harga_beli INTEGER,
        harga_jual INTEGER,
        stok INTEGER,
        foto TEXT,
        kategori TEXT
      )
    ''');

    // Tabel Header Transaksi
    await db.execute('''
      CREATE TABLE TRANSAKSI (
        id_transaksi INTEGER PRIMARY KEY AUTOINCREMENT,
        nomor_transaksi TEXT,
        id_toko INTEGER,
        id_kasir INTEGER,
        tgl_transaksi TEXT,
        total_harga INTEGER,
        bayar INTEGER,
        kembalian INTEGER,
        status TEXT DEFAULT 'SUKSES',
        FOREIGN KEY (id_toko) REFERENCES TOKO (id_toko),
        FOREIGN KEY (id_kasir) REFERENCES USER (id_user)
      )
    ''');

    // Tabel Detail Item Transaksi
    await db.execute('''
      CREATE TABLE DETAIL_TRANSAKSI (
        id_detail INTEGER PRIMARY KEY AUTOINCREMENT,
        id_transaksi INTEGER,
        id_barang INTEGER,
        jumlah INTEGER,
        harga_at_time INTEGER,
        subtotal INTEGER,
        FOREIGN KEY (id_transaksi) REFERENCES TRANSAKSI (id_transaksi),
        FOREIGN KEY (id_barang) REFERENCES BARANG (id_barang)
      )
    ''');

    // Tambahkan User Admin Default
    await db.insert('USER', {
      'nama_user': 'Admin',
      'username': 'admin',
      'password': 'admin123', // Peringatan: Gunakan hashing password di aplikasi nyata
      'role': 'ADMIN'
    });
  }

  // --- CRUD Generic Methods ---

  Future<int> insert(String table, Map<String, dynamic> data) async {
    Database db = await database;
    return await db.insert(table, data);
  }

  Future<List<Map<String, dynamic>>> queryAll(String table) async {
    Database db = await database;
    return await db.query(table);
  }

  Future<int> update(String table, Map<String, dynamic> data, String idColumn, int idValue) async {
    Database db = await database;
    return await db.update(
      table,
      data,
      where: '$idColumn = ?',
      whereArgs: [idValue],
    );
  }

  Future<int> delete(String table, String idColumn, int idValue) async {
    Database db = await database;
    return await db.delete(
      table,
      where: '$idColumn = ?',
      whereArgs: [idValue],
    );
  }

  // Custom Raw Query
  Future<List<Map<String, dynamic>>> rawQuery(String sql, [List<dynamic>? arguments]) async {
    Database db = await database;
    return await db.rawQuery(sql, arguments);
  }

  // Transaction method for bulk operations
  Future<void> transaction(Future<void> Function(Transaction txn) action) async {
    Database db = await database;
    await db.transaction(action);
  }

  // --- Specialized BARANG Methods ---

  Future<Map<String, int>> getBarangStats() async {
    Database db = await database;
    var result = await db.rawQuery('SELECT COUNT(*) as total_jenis, SUM(stok) as total_stok FROM BARANG');
    if (result.isNotEmpty) {
      return {
        'total_jenis': (result.first['total_jenis'] as int? ?? 0),
        'total_stok': (result.first['total_stok'] as int? ?? 0),
      };
    }
    return {'total_jenis': 0, 'total_stok': 0};
  }

  Future<List<Map<String, dynamic>>> searchBarang(String query) async {
    Database db = await database;
    return await db.query(
      'BARANG',
      where: 'nama_barang LIKE ? OR kode_barcode LIKE ?',
      whereArgs: ['%$query%', '%$query%'],
    );
  }

  // --- TRANSAKSI Methods ---

  Future<bool> saveTransaksi({
    required String nomorTransaksi,
    required int idToko,
    required int idKasir,
    required int totalHarga,
    required int bayar,
    required int kembalian,
    required List<Map<String, dynamic>> items, // [{id_barang, jumlah, harga, subtotal}]
  }) async {
    Database db = await database;
    try {
      await db.transaction((txn) async {
        // 1. Simpan Header Transaksi
        int idTransaksi = await txn.insert('TRANSAKSI', {
          'nomor_transaksi': nomorTransaksi,
          'id_toko': idToko,
          'id_kasir': idKasir,
          'tgl_transaksi': DateTime.now().toIso8601String(),
          'total_harga': totalHarga,
          'bayar': bayar,
          'kembalian': kembalian,
          'status': 'SUKSES',
        });

        // 2. Simpan Detail Transaksi & Update Stok
        for (var item in items) {
          await txn.insert('DETAIL_TRANSAKSI', {
            'id_transaksi': idTransaksi,
            'id_barang': item['id_barang'],
            'jumlah': item['jumlah'],
            'harga_at_time': item['harga_at_time'],
            'subtotal': item['subtotal'],
          });

          // Update Stok Barang
          await txn.execute(
            'UPDATE BARANG SET stok = stok - ? WHERE id_barang = ?',
            [item['jumlah'], item['id_barang']],
          );
        }
      });
      return true;
    } catch (e) {
      print('Error saving transaction: $e');
      return false;
    }
  }

  // --- RIWAYAT & BATAL Methods ---

  Future<List<Map<String, dynamic>>> getRiwayatTransaksi() async {
    Database db = await database;
    return await db.rawQuery('''
      SELECT T.*, U.nama_user as nama_kasir 
      FROM TRANSAKSI T 
      LEFT JOIN USER U ON T.id_kasir = U.id_user 
      ORDER BY T.tgl_transaksi DESC
    ''');
  }

  Future<List<Map<String, dynamic>>> getDetailTransaksiWithBarang(int idTransaksi) async {
    Database db = await database;
    return await db.rawQuery('''
      SELECT D.*, B.nama_barang 
      FROM DETAIL_TRANSAKSI D 
      LEFT JOIN BARANG B ON D.id_barang = B.id_barang 
      WHERE D.id_transaksi = ?
    ''', [idTransaksi]);
  }

  Future<bool> batalTransaksi(int idTransaksi) async {
    Database db = await database;
    try {
      await db.transaction((txn) async {
        // 1. Update Status Header
        await txn.update(
          'TRANSAKSI',
          {'status': 'BATAL'},
          where: 'id_transaksi = ?',
          whereArgs: [idTransaksi],
        );

        // 2. Ambil Detail untuk mengembalikan stok
        List<Map<String, dynamic>> items = await txn.query(
          'DETAIL_TRANSAKSI',
          where: 'id_transaksi = ?',
          whereArgs: [idTransaksi],
        );

        // 3. Kembalikan Stok
        for (var item in items) {
          await txn.execute(
            'UPDATE BARANG SET stok = stok + ? WHERE id_barang = ?',
            [item['jumlah'], item['id_barang']],
          );
        }
      });
      return true;
    } catch (e) {
      print('Error canceling transaction: $e');
      return false;
    }
  }

  // --- LAPORAN Methods ---

  Future<Map<String, dynamic>> getLaporanRingkasan({DateTime? start, DateTime? end}) async {
    Database db = await database;
    
    String dateFilter = "";
    List<String> args = [];
    if (start != null && end != null) {
      dateFilter = "AND tgl_transaksi BETWEEN ? AND ?";
      args = [start.toIso8601String(), end.toIso8601String()];
    }
    
    // Omset & Transaksi
    var resTrx = await db.rawQuery('''
      SELECT 
        SUM(total_harga) as omset, 
        COUNT(*) as total_trx 
      FROM TRANSAKSI 
      WHERE status = 'SUKSES' $dateFilter
    ''', args);

    // Total Item Terjual
    var resItems = await db.rawQuery('''
      SELECT SUM(D.jumlah) as total_item 
      FROM DETAIL_TRANSAKSI D
      JOIN TRANSAKSI T ON D.id_transaksi = T.id_transaksi
      WHERE T.status = 'SUKSES' $dateFilter
    ''', args);

    // Estimasi Keuntungan & Modal
    // Modal = SUM(B.harga_beli * D.jumlah)
    // Profit = SUM((D.harga_at_time - B.harga_beli) * D.jumlah)
    var resProfit = await db.rawQuery('''
      SELECT 
        SUM(B.harga_beli * D.jumlah) as modal,
        SUM((D.harga_at_time - B.harga_beli) * D.jumlah) as profit
      FROM DETAIL_TRANSAKSI D
      JOIN BARANG B ON D.id_barang = B.id_barang
      JOIN TRANSAKSI T ON D.id_transaksi = T.id_transaksi
      WHERE T.status = 'SUKSES' $dateFilter
    ''', args);

    return {
      'omset': resTrx.first['omset'] ?? 0,
      'total_trx': resTrx.first['total_trx'] ?? 0,
      'total_item': resItems.first['total_item'] ?? 0,
      'modal': resProfit.first['modal'] ?? 0,
      'profit': resProfit.first['profit'] ?? 0,
    };
  }

  Future<List<Map<String, dynamic>>> getProdukTerlaris({DateTime? start, DateTime? end}) async {
    Database db = await database;
    
    String dateFilter = "";
    List<String> args = [];
    if (start != null && end != null) {
      dateFilter = "AND T.tgl_transaksi BETWEEN ? AND ?";
      args = [start.toIso8601String(), end.toIso8601String()];
    }

    return await db.rawQuery('''
      SELECT B.nama_barang, SUM(D.jumlah) as terjual
      FROM DETAIL_TRANSAKSI D
      JOIN BARANG B ON D.id_barang = B.id_barang
      JOIN TRANSAKSI T ON D.id_transaksi = T.id_transaksi
      WHERE T.status = 'SUKSES' $dateFilter
      GROUP BY B.id_barang
      ORDER BY terjual DESC
      LIMIT 5
    ''', args);
  }

  Future<List<Map<String, dynamic>>> getPenjualanPerKategori({DateTime? start, DateTime? end}) async {
    Database db = await database;
    
    String dateFilter = "";
    List<String> args = [];
    if (start != null && end != null) {
      dateFilter = "AND T.tgl_transaksi BETWEEN ? AND ?";
      args = [start.toIso8601String(), end.toIso8601String()];
    }

    return await db.rawQuery('''
      SELECT B.kategori, SUM(D.subtotal) as total_omset
      FROM DETAIL_TRANSAKSI D
      JOIN BARANG B ON D.id_barang = B.id_barang
      JOIN TRANSAKSI T ON D.id_transaksi = T.id_transaksi
      WHERE T.status = 'SUKSES' $dateFilter
      GROUP BY B.kategori
      ORDER BY total_omset DESC
    ''', args);
  }

  // --- AUTH Methods ---

  Future<Map<String, dynamic>?> loginUser(String username, String password) async {
    Database db = await database;
    var res = await db.query(
      'USER',
      where: 'username = ? AND password = ?',
      whereArgs: [username, password],
    );
    
    if (res.isNotEmpty) {
      return res.first;
    }
    return null;
  }

  Future close() async {
    Database db = await database;
    db.close();
  }
}
