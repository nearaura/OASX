class MainDestination {
  const MainDestination({
    this.primaryMenuId,
    required this.id,
    required this.label,
    this.title,
  });

  static const metaKey = 'mainDestination';

  final String? primaryMenuId;
  final String id;
  final String label;
  final String? title;
}
