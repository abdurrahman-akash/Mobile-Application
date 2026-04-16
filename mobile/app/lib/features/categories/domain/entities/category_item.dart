class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.name,
    required this.type,
    this.icon,
    this.color,
  });

  final String id;
  final String name;
  final String type;
  final String? icon;
  final String? color;

  factory CategoryItem.fromJson(Map<String, dynamic> json) {
    return CategoryItem(
      id: _readString(json['_id']).isEmpty
          ? _readString(json['id'])
          : _readString(json['_id']),
      name: _readString(json['name']),
      type: _readString(json['type']),
      icon: _readNullableString(json['icon']),
      color: _readNullableString(json['color']),
    );
  }
}

String _readString(dynamic value) {
  return value?.toString() ?? '';
}

String? _readNullableString(dynamic value) {
  final normalized = value?.toString().trim() ?? '';
  if (normalized.isEmpty || normalized == 'null') {
    return null;
  }
  return normalized;
}
