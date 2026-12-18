part of '../main.dart';

class ListSearch {
  final String term;
  const ListSearch({required this.term});
  factory ListSearch.parse(String input) =>
      ListSearch(term: input.trim().toLowerCase());
  bool get isActive => term.isNotEmpty;
  bool get isItemSearch => isActive;
  bool matchesText(String text) =>
      isActive && text.toLowerCase().contains(term);
  bool matchesItem(ListItem item) =>
      matchesText(item.title) || matchesText(item.description);
  bool matchesList(MyList list) =>
      !isActive ||
      matchesText(list.title) ||
      matchesText(list.description) ||
      list.items.any(matchesItem);
}
