class DetailTransaksiModel {
  int? idDetail;
  int? idTransaksi;
  int? idBarang;
  int? jumlah;
  int? hargaAtTime;
  int? subtotal;

  DetailTransaksiModel({
    this.idDetail,
    this.idTransaksi,
    this.idBarang,
    this.jumlah,
    this.hargaAtTime,
    this.subtotal,
  });

  Map<String, dynamic> toMap() {
    return {
      'id_detail': idDetail,
      'id_transaksi': idTransaksi,
      'id_barang': idBarang,
      'jumlah': jumlah,
      'harga_at_time': hargaAtTime,
      'subtotal': subtotal,
    };
  }

  factory DetailTransaksiModel.fromMap(Map<String, dynamic> map) {
    return DetailTransaksiModel(
      idDetail: map['id_detail'],
      idTransaksi: map['id_transaksi'],
      idBarang: map['id_barang'],
      jumlah: map['jumlah'],
      hargaAtTime: map['harga_at_time'],
      subtotal: map['subtotal'],
    );
  }
}
