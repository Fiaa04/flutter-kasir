class TokoModel {
  int? idToko;
  String? namaToko;
  String? alamat;
  String? telepon;
  String? slogan;
  String? logo;
  String? tiktok;
  String? instagram;
  String? facebook;
  String? web;
  String? telegramToken;
  String? telegramChatId;

  TokoModel({
    this.idToko,
    this.namaToko,
    this.alamat,
    this.telepon,
    this.slogan,
    this.logo,
    this.tiktok,
    this.instagram,
    this.facebook,
    this.web,
    this.telegramToken,
    this.telegramChatId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id_toko': idToko,
      'nama_toko': namaToko,
      'alamat': alamat,
      'telepon': telepon,
      'slogan': slogan,
      'logo': logo,
      'tiktok': tiktok,
      'instagram': instagram,
      'facebook': facebook,
      'web': web,
      'telegram_token': telegramToken,
      'telegram_chat_id': telegramChatId,
    };
  }

  factory TokoModel.fromMap(Map<String, dynamic> map) {
    return TokoModel(
      idToko: map['id_toko'],
      namaToko: map['nama_toko'],
      alamat: map['alamat'],
      telepon: map['telepon'],
      slogan: map['slogan'],
      logo: map['logo'],
      tiktok: map['tiktok'],
      instagram: map['instagram'],
      facebook: map['facebook'],
      web: map['web'],
      telegramToken: map['telegram_token'],
      telegramChatId: map['telegram_chat_id'],
    );
  }
}
