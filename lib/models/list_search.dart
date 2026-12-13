part of '../main.dart';

enum SearchMode { list, item, description }

class ListSearch {
  final SearchMode mode;
  final String term;

  const ListSearch({required this.mode, required this.term});

  factory ListSearch.parse(String input) {
    final query = input.trim().toLowerCase();

    if (query.startsWith('item:')) {
      return ListSearch(mode: SearchMode.item, term: query.substring(5).trim());
    }

    if (query.startsWith('desc:')) {
      return ListSearch(
        mode: SearchMode.description,
        term: query.substring(query.indexOf(':') + 1).trim(),
      );
    }

    return ListSearch(mode: SearchMode.list, term: query);
  }

  bool get isActive => term.isNotEmpty;

  bool get isItemSearch => isActive && mode != SearchMode.list;

  bool matchesItem(ListItem item) {
    if (!isActive) return false;

    switch (mode) {
      case SearchMode.item:
        return item.title.toLowerCase().contains(term);

      case SearchMode.description:
        return item.description.toLowerCase().contains(term);

      case SearchMode.list:
        return false;
    }
  }

  bool matchesList(MyList list) {
    if (!isActive) return true;

    switch (mode) {
      case SearchMode.list:
        return list.title.toLowerCase().contains(term);

      case SearchMode.item:
      case SearchMode.description:
        return list.items.any(matchesItem);
    }
  }
}
