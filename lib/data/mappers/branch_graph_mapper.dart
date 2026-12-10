import '../../domain/models/branch_graph.dart';
import 'genealogy_mapper.dart';
import 'json_reader.dart';

BranchGraphSlice decodeBranchGraph(Object? data) {
  final json = jsonObject(data);
  final graphJson = jsonObject(json['graph']);
  if (requiredField<int>(graphJson, 'version') < 0) {
    throw const FormatException();
  }
  final graph = decodeFamilyGraph(graphJson);
  final nodeIds = graph.nodes.map((node) => node.id).toSet();
  final markers = requiredField<List<dynamic>>(json, 'branches').map((entry) {
    final marker = jsonObject(entry);
    final rootMemberId = positiveId(marker, 'rootMemberId');
    if (!nodeIds.contains(rootMemberId)) {
      throw const FormatException();
    }
    return FamilyBranchMarker(
      id: positiveId(marker, 'branchId'),
      name: requiredField<String>(marker, 'name'),
      rootMemberId: rootMemberId,
      expandable: requiredField<bool>(marker, 'expandable'),
    );
  });
  final nextRoot = json['nextRootAfterId'];
  if (nextRoot != null && (nextRoot is! int || nextRoot <= 0)) {
    throw const FormatException();
  }
  return BranchGraphSlice(
    graph: graph,
    markers: List.unmodifiable(markers),
    branchId: json['branchId'] == null ? null : positiveId(json, 'branchId'),
    nextRootAfterId: nextRoot as int?,
  );
}
