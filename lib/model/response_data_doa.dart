class ResponseDataDoa {
  ResponseDataDoa({
    this.id,
    this.doa,
    this.ayat,
    this.latin,
    this.artinya,
  });

  ResponseDataDoa.fromJson(dynamic json) {
    id = json['id']?.toString();
    doa = json['doa']?.toString();
    ayat = json['ayat']?.toString();
    latin = json['latin']?.toString();
    artinya = json['artinya']?.toString();
  }

  String? id;
  String? doa;
  String? ayat;
  String? latin;
  String? artinya;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['id'] = id;
    map['doa'] = doa;
    map['ayat'] = ayat;
    map['latin'] = latin;
    map['artinya'] = artinya;
    return map;
  }
}
