class UserModel {
  int? idUser;
  String? namaUser;
  String? username;
  String? password;
  String? role;

  UserModel({
    this.idUser,
    this.namaUser,
    this.username,
    this.password,
    this.role,
  });

  Map<String, dynamic> toMap() {
    return {
      'id_user': idUser,
      'nama_user': namaUser,
      'username': username,
      'password': password,
      'role': role,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      idUser: map['id_user'],
      namaUser: map['nama_user'],
      username: map['username'],
      password: map['password'],
      role: map['role'],
    );
  }
}
