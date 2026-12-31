class MainDestination {
  const MainDestination({
    this.menuId,
    required this.id,
    required this.label,
    this.title,
  });

  static const metaKey = 'mainDestination';

  final String? menuId;
  final String id;
  final String label;
  final String? title;
}
