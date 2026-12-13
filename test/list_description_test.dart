import 'package:flutter_test/flutter_test.dart';
import 'package:my_list_app/models/list_models.dart';

void main() {
  test('list description survives JSON serialization', () {
    final list = MyList(
      id: 'list-1',
      title: 'Shopping',
      description: 'Things to buy this week',
      items: [
        ListItem(
          id: 'item-1',
          title: 'Milk',
          description: 'Two litres',
        ),
      ],
    );

    final restored = MyList.fromJson(list.toJson());

    expect(restored.id, 'list-1');
    expect(restored.title, 'Shopping');
    expect(restored.description, 'Things to buy this week');
    expect(restored.items.single.description, 'Two litres');
  });

  test('older saved lists without descriptions still load', () {
    final restored = MyList.fromJson({
      'id': 'old-list',
      'title': 'Old list',
      'items': [
        {'id': 'old-item', 'title': 'Old item'},
      ],
    });

    expect(restored.description, isEmpty);
    expect(restored.items.single.description, isEmpty);
  });
}