// Myanmar calendar conversion ported from mmcal by Yan Naing Aye.
//
// MIT License
//
// Copyright (c) 2018 Yan Naing Aye (https://github.com/yan9a/mmcal)
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

import '../../features/mobile/common.dart';

/// Represents a date in the traditional Myanmar lunisolar calendar.
class MyanmarDate {
  final int year;
  final int month;
  final int moonPhase; // 0: waxing, 1: full moon, 2: waning, 3: new moon
  final int day; // 1..15 (fortnight day)

  const MyanmarDate({
    required this.year,
    required this.month,
    required this.moonPhase,
    required this.day,
  });

  static const _monthNames = [
    'ပထမဝါဆို', // 0: First Waso
    'တန်ခူး', // 1: Tagu
    'ကဆုန်', // 2: Kason
    'နယုန်', // 3: Nayon
    'ဝါဆို', // 4: Waso / Second Waso
    'ဝါခေါင်', // 5: Wagaung
    'တော်သလင်း', // 6: Tawthalin
    'သီတင်းကျွတ်', // 7: Thadingyut
    'တန်ဆောင်မုန်း', // 8: Tazaungmon
    'နတ်တော်', // 9: Nadaw
    'ပြာသို', // 10: Pyatho
    'တပို့တွဲ', // 11: Tabodwe
    'တပေါင်း', // 12: Tabaung
  ];

  static const _phaseNames = ['လဆန်း', 'လပြည့်', 'လဆုတ်', 'လကွယ်'];

  String get monthName =>
      month >= 0 && month < _monthNames.length ? _monthNames[month] : '';

  bool get isSabbath => moonPhase == 1 || moonPhase == 3 || day == 8;

  String get shortLabel => switch (moonPhase) {
    1 => 'လပြည့်',
    3 => 'လကွယ်',
    _ => burmeseNumber(day),
  };

  String get fullLabel {
    final yearText = toBurmeseDigits('$year');
    final base = switch (moonPhase) {
      1 || 3 => '$yearText ခုနှစ် $monthName${_phaseNames[moonPhase]}နေ့',
      _ =>
        '$yearText ခုနှစ် $monthName${_phaseNames[moonPhase]} ${burmeseNumber(day)} ရက်',
    };
    return isSabbath ? '$base၊ ဥပုသ်နေ့' : base;
  }
}

/// Converts a Gregorian date (year, month, day only) to [MyanmarDate].
MyanmarDate myanmarDateFromGregorian(DateTime date) {
  final jd = _gregorianToJdn(date.year, date.month, date.day);
  return _jdnToMyanmar(jd);
}

/// Returns the Myanmar year and month span header for a Gregorian [month].
String myanmarMonthHeader(DateTime month) {
  final first = myanmarDateFromGregorian(DateTime(month.year, month.month, 1));
  final last = myanmarDateFromGregorian(
    DateTime(month.year, month.month + 1, 0),
  );
  final yearPart = first.year == last.year
      ? '${toBurmeseDigits('${first.year}')} ခုနှစ်'
      : '${toBurmeseDigits('${first.year}')}–${toBurmeseDigits('${last.year}')} ခုနှစ်';
  final monthPart = first.month == last.month
      ? first.monthName
      : '${first.monthName} – ${last.monthName}';
  return '$yearPart၊ $monthPart';
}

int _gregorianToJdn(int year, int month, int day) {
  final a = (14 - month) ~/ 12;
  final y = year + 4800 - a;
  final m = month + 12 * a - 3;
  return day +
      ((153 * m + 2) ~/ 5) +
      365 * y +
      (y ~/ 4) -
      (y ~/ 100) +
      (y ~/ 400) -
      32045;
}

({int myt, int tg1}) _chkMy(int my) {
  var yd = 0;
  var y1 = _chkWatat(my);
  var myt = y1.watat;
  late ({int fm, int watat}) y2;
  do {
    yd++;
    y2 = _chkWatat(my - yd);
  } while (y2.watat == 0 && yd < 3);
  if (myt != 0) {
    final nd = (y1.fm - y2.fm) % 354;
    myt = (nd ~/ 31) + 1;
  }
  final tg1 = y2.fm + 354 * yd - 102;
  return (myt: myt, tg1: tg1);
}

({int fm, int watat}) _chkWatat(int my) {
  const sy = 1577917828.0 / 4320000.0;
  const lm = 1577917828.0 / 53433336.0;
  const mo = 1954168.050623;

  // Constants for Era 3 (Myanmar year 1312 onward).
  final ta = (sy / 12 - lm) * 4;
  var ed = (sy * (my + 3739)) % lm;
  if (ed < ta) ed += lm;

  var fm = (sy * my + mo - ed + 4.5 * lm - 0.5).round();
  if (my == 1377) fm += 1;

  var watat = ed >= lm - (sy / 12 - lm) * 8 ? 1 : 0;
  if (my == 1344 || my == 1345) watat ^= 1;
  return (fm: fm, watat: watat);
}

MyanmarDate _jdnToMyanmar(int jd) {
  const sy = 1577917828.0 / 4320000.0;
  const mo = 1954168.050623;
  final my = ((jd - 0.5 - mo) / sy).floor();
  final yo = _chkMy(my);
  var dd = jd - yo.tg1 + 1;
  final b = (yo.myt / 2).floor();
  final c = (1 / (yo.myt + 1)).floor();
  final myl = 354 + (1 - c) * 30 + b;
  final mmt = ((dd - 1) / myl).floor();
  dd -= mmt * myl;
  final a = ((dd + 423) / 512).floor();
  var mm = ((dd - b * a + c * a * 30 + 29.26) / 29.544).floor();
  final e = ((mm + 12) / 16).floor();
  final f = ((mm + 11) / 16).floor();
  final md = dd - (29.544 * mm - 29.26).floor() - b * e + c * f * 30;
  mm += f * 3 - e * 4;
  var mml = 30 - mm % 2;
  if (mm == 3) mml += b;
  final mp = ((md + 1) / 16).floor() + (md / 16).floor() + (md / mml).floor();
  final fd = md - 15 * (md ~/ 16);
  return MyanmarDate(year: my, month: mm, moonPhase: mp, day: fd);
}
