class FavoriteFile {
  final String fileHistoryId;
  final DateTime favoritedDate;
  final String? customName;

  FavoriteFile({
    required this.fileHistoryId,
    required this.favoritedDate,
    this.customName,
  });
}