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
  String? groupId;
  String title;
  int duplicateIndex;
  String get displayTitle =>
      duplicateIndex > 1 ? '$title ($duplicateIndex)' : title;
  String description;
  final List<ListItem> items;

  MyList({
    String? id,
    this.groupId,
    this.duplicateIndex = 1,
    required this.title,
    this.description = '',
    List<ListItem>? items,
  }) : id = id ?? _uuid.v4(),
       items = items ?? [];

  factory MyList.fromJson(Map<String, dynamic> json) => MyList(
    id: json['id'] as String,
    groupId: json['groupId'] as String?,
    duplicateIndex: (json['duplicateIndex'] as int?) ?? 1,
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
    if (groupId != null) 'groupId': groupId,
    'items': items.map((item) => item.toJson()).toList(),
  };
}

// Groups are flat collections; lists keep their own stable IDs and items.
class ListGroup {
  final String id;
  String title;
  int duplicateIndex;
  String get displayTitle =>
      duplicateIndex > 1 ? '$title ($duplicateIndex)' : title;
  String description;

  ListGroup({
    String? id,
    required this.title,
    this.description = '',
    this.duplicateIndex = 1,
  }) : id = id ?? _uuid.v4();

  factory ListGroup.fromJson(Map<String, dynamic> json) => ListGroup(
    id: json['id'] as String,
    duplicateIndex: (json['duplicateIndex'] as int?) ?? 1,
    title: json['title'] as String,
    description: (json['description'] as String?) ?? '',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
  };
}
