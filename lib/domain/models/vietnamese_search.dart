abstract final class VietnameseSearch {
  static String fold(String value) {
    const groups = {
      'a': 'àáạảãâầấậẩẫăằắặẳẵ',
      'e': 'èéẹẻẽêềếệểễ',
      'i': 'ìíịỉĩ',
      'o': 'òóọỏõôồốộổỗơờớợởỡ',
      'u': 'ùúụủũưừứựửữ',
      'y': 'ỳýỵỷỹ',
      'd': 'đ',
    };
    var result = value.toLowerCase().replaceAll(RegExp(r'[\u0300-\u036f]'), '');
    for (final entry in groups.entries) {
      result = result.replaceAll(RegExp('[${entry.value}]'), entry.key);
    }
    return result.trim().replaceAll(RegExp(r'\s+'), ' ');
  }
}
