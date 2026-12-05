import 'dart:ui' show Offset;

/// The five areas of the head where letters are made, as the makhraj diagram
/// colours them. The throat is one area drawn in three bands, deepest first.
enum MakhrajArea { jawf, halqDeep, halqMiddle, halqNear, lisaan, shafatain, khayshum }

/// One makhraj: where a group of letters is made.
///
/// [id]s are the backend's (`MAKHRAJ_LABELS` in backend/app/tajweed_reference.py,
/// which the recitation verdicts use), plus `jawf` for the madd letters, which
/// the backend does not label because it never flags them. [point] is in the
/// diagram's design box (`MakhrajHead`), on the drawn tongue, throat or lips;
/// a profile drawing cannot show the side of the tongue, so ض is placed on its
/// edge and the name says "side".
class Makhraj {
  final String id;
  final String name;
  final String nameAr;
  final String letters;
  final MakhrajArea area;
  final Offset? point;
  const Makhraj(this.id, this.name, this.nameAr, this.letters, this.area, this.point);
}

const Map<String, Makhraj> makharij = {
  'jawf': Makhraj('jawf', 'The open mouth and throat', 'الجوف', 'ا و ي', MakhrajArea.jawf, null),
  'aqsal_halq': Makhraj('aqsal_halq', 'Deepest throat', 'أقصى الحلق', 'ء ه', MakhrajArea.halqDeep, Offset(160, 344)),
  'wasat_al_halq': Makhraj('wasat_al_halq', 'Middle of the throat', 'وسط الحلق', 'ع ح', MakhrajArea.halqMiddle, Offset(160, 318)),
  'adnal_halq': Makhraj('adnal_halq', 'Nearest part of the throat', 'أدنى الحلق', 'غ خ', MakhrajArea.halqNear, Offset(160, 292)),
  'aqsal_lisan_qaf': Makhraj('aqsal_lisan_qaf', 'Deepest part of the tongue', 'أقصى اللسان', 'ق', MakhrajArea.lisaan, Offset(143, 246)),
  'aqsal_lisan_kaf': Makhraj('aqsal_lisan_kaf', 'Deepest tongue, further forward', 'أقصى اللسان', 'ك', MakhrajArea.lisaan, Offset(131, 245)),
  'wasat_al_lisan': Makhraj('wasat_al_lisan', 'Middle of the tongue', 'وسط اللسان', 'ج ش ي', MakhrajArea.lisaan, Offset(108, 243)),
  'janib_al_lisan': Makhraj('janib_al_lisan', 'Side of the tongue', 'حافة اللسان', 'ض', MakhrajArea.lisaan, Offset(118, 247)),
  'taraf_al_lisan_lam': Makhraj('taraf_al_lisan_lam', 'Tongue tip against the gums', 'طرف اللسان', 'ل', MakhrajArea.lisaan, Offset(88, 246)),
  'taraf_al_lisan_noon': Makhraj('taraf_al_lisan_noon', 'Tongue tip (noon)', 'طرف اللسان', 'ن', MakhrajArea.lisaan, Offset(83, 247)),
  'taraf_al_lisan_reh': Makhraj('taraf_al_lisan_reh', 'Tongue tip (raa)', 'طرف اللسان', 'ر', MakhrajArea.lisaan, Offset(93, 245.5)),
  'taraf_al_lisan_tdt': Makhraj('taraf_al_lisan_tdt', 'Tongue tip and incisor roots', 'طرف اللسان', 'ط د ت', MakhrajArea.lisaan, Offset(78, 249)),
  'taraf_al_lisan_szs': Makhraj('taraf_al_lisan_szs', 'Tongue tip between the incisors', 'طرف اللسان', 'ص ز س', MakhrajArea.lisaan, Offset(72, 252)),
  'taraf_al_lisan_thdhz': Makhraj('taraf_al_lisan_thdhz', 'Tongue tip and incisor tips', 'طرف اللسان', 'ظ ذ ث', MakhrajArea.lisaan, Offset(67, 255)),
  'batn_ush_shafah': Makhraj('batn_ush_shafah', 'Inside of the lower lip', 'بطن الشفة', 'ف', MakhrajArea.shafatain, Offset(63, 259)),
  'ash_shafatain': Makhraj('ash_shafatain', 'Both lips', 'الشفتان', 'ب م و', MakhrajArea.shafatain, Offset(59, 254.5)),
};

/// The areas in the order the diagram's legend names them.
const List<(MakhrajArea, String)> makhrajLegend = [
  (MakhrajArea.jawf, 'Jawf'),
  (MakhrajArea.halqNear, 'Halq'),
  (MakhrajArea.lisaan, 'Lisaan'),
  (MakhrajArea.shafatain, 'Shafatain'),
  (MakhrajArea.khayshum, 'Khayshum'),
];
