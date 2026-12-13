import 'package:uuid/uuid.dart';

final _uuid = Uuid();

class ListItem {
  final String id;
  String title;
  String description;

  ListItem({String? id, required this.title, this.description = ''})
    : id = id ?? _uuid.v4();

  factory ListItem.fromJson(Map<String, dynamic> json) => ListItem(
    id: json['id'] as String,
    title: json['title'] as String,
    description: (json['description'] as String?) ?? '',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
  };
}

class MyList {
  final String id;
  String title;
  String description;
  final List<ListItem> items;

  MyList({
    String? id,
    required this.title,
    this.description = '',
    List<ListItem>? items,
  }) : id = id ?? _uuid.v4(),
       items = items ?? [];

  factory MyList.fromJson(Map<String, dynamic> json) => MyList(
    id: json['id'] as String,
    title: json['title'] as String,
    description: (json['description'] as String?) ?? '',
    items: (json['items'] as List)
        .map(
          (item) => ListItem.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'items': items.map((item) => item.toJson()).toList(),
  };
}
