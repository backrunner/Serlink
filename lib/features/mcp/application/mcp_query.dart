/// Always filter the already redacted host representation. Strict mode must
/// not allow testing membership of a hidden group or tag by observing counts.
Object mcpListResult(
  List<Map<String, Object?>> rows,
  Map<String, dynamic> args, {
  bool alwaysPage = false,
}) {
  const options = {
    'query',
    'tag',
    'groupId',
    'view',
    'cursor',
    'limit',
    'type',
    'state',
  };
  if (!alwaysPage && !args.keys.any(options.contains)) return rows;
  final query = (args['query'] as String? ?? '').trim().toLowerCase();
  final filtered = rows.where((row) {
    for (final field in ['groupId', 'type', 'state']) {
      if (args[field] != null && row[field] != args[field]) return false;
    }
    final tags =
        (row['tags'] as List?)?.whereType<String>() ?? const <String>[];
    if (args['tag'] != null && !tags.contains(args['tag'])) return false;
    return query.isEmpty ||
        [
          for (final key in [
            'id',
            'displayName',
            'name',
            'hostname',
            'taskId',
            'remotePath',
          ])
            if (row[key] != null) row[key].toString(),
          ...tags,
        ].any((value) => value.toLowerCase().contains(query));
  }).toList();
  final start = (args['cursor'] as int? ?? 0).clamp(0, filtered.length);
  final end = (start + (args['limit'] as int? ?? 50).clamp(1, 200)).clamp(
    start,
    filtered.length,
  );
  return {
    'items': [
      for (final row in filtered.getRange(start, end))
        if (args['view'] == 'summary')
          {
            for (final key in ['id', 'displayName', 'tags', 'groupId'])
              if (row.containsKey(key)) key: row[key],
          }
        else
          row,
    ],
    'total': filtered.length,
    'hasMore': end < filtered.length,
    'nextCursor': end,
  };
}
