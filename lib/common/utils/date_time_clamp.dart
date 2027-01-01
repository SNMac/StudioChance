extension DateTimeClamp on DateTime {
  /// [min]보다 이르면 [min], [max]보다 늦으면 [max]
  DateTime clampTo(DateTime min, DateTime max) {
    if (isBefore(min)) return min;
    if (isAfter(max)) return max;
    return this;
  }

  /// [min]과 [max] 사이(둘 다 포함)가 아니면 null
  DateTime? ifWithin(DateTime min, DateTime max) =>
      isBefore(min) || isAfter(max) ? null : this;
}
