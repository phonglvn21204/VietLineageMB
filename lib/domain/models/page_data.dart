class PageData<T> {
  const PageData(this.items, {required this.last});
  final List<T> items;
  final bool last;
}
