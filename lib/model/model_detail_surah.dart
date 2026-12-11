class ModelDetailSurah {
  final String? strArabic;
  final String? strLatin;
  final String? strArti;
  final String? audio;

  ModelDetailSurah({this.strArabic, this.strLatin, this.strArti, this.audio});

  factory ModelDetailSurah.fromJson(Map<String, dynamic> json) {
    return ModelDetailSurah(
      strArabic: json['ar'],
      strLatin: json['tr'],
      strArti: json['idn'],
      audio: json['audio'],
    );
  }
}
