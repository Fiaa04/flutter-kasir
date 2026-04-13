class TransaksiModel {
  int? idTransaksi;
  String? nomorTransaksi;
  int? idToko;
  int? idKasir;
  String? tglTransaksi;
  int? totalHarga;
  int? bayar;
  int? kembalian;
  String? status;

  TransaksiModel({
    this.idTransaksi,
    this.nomorTransaksi,
    this.idToko,
    this.idKasir,
    this.tglTransaksi,
    this.totalHarga,
    this.bayar,
    this.kembalian,
    this.status = 'SUKSES',
  });

  Map<String, dynamic> toMap() {
    return {
      'id_transaksi': idTransaksi,
      'nomor_transaksi': nomorTransaksi,
      'id_toko': idToko,
      'id_kasir': idKasir,
      'tgl_transaksi': tglTransaksi,
      'total_harga': totalHarga,
      'bayar': bayar,
      'kembalian': kembalian,
      'status': status,
    };
  }

  factory TransaksiModel.fromMap(Map<String, dynamic> map) {
    return TransaksiModel(
      idTransaksi: map['id_transaksi'],
      nomorTransaksi: map['nomor_transaksi'],
      idToko: map['id_toko'],
      idKasir: map['id_kasir'],
      tglTransaksi: map['tgl_transaksi'],
      totalHarga: map['total_harga'],
      bayar: map['bayar'],
      kembalian: map['kembalian'],
      status: map['status'],
    );
  }
}
