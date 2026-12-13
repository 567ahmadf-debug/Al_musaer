class Category {
  const Category({required this.id, required this.name});
  final String id;
  final String name;

  factory Category.fromMap(Map<String, Object?> m) => Category(id: m['id'] as String, name: m['name'] as String);
  Map<String, Object?> toMap() => {'id': id, 'name': name};
}
