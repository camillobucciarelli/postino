/// Every id of [pages], the listing of a Cestino whose ids never change (#378).
Future<Set<String>> allIn(Stream<Set<String>> pages) async => {await for (final page in pages) ...page};

/// Those of [ids] in [pages], read up to the one with the last of them: the look right before a deletion.
Future<Set<String>> stillIn(Stream<Set<String>> pages, Set<String> ids) async {
  final found = <String>{};
  await for (final page in pages) {
    found.addAll(ids.intersection(page));
    if (found.length == ids.length) break;
  }
  return found;
}
