/// Chapter numbers may have halves, so they are shown without a trailing `.0`.
String formatChapterNumber(double number) {
  if (number == number.roundToDouble()) return number.toInt().toString();
  return number.toString();
}

/// One decimal place, used for manga ratings.
String formatRating(double rating) => rating.toStringAsFixed(1);
