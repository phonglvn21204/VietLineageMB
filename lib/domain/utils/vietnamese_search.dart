/// Case-insensitive search for Vietnamese names, without changing displayed data.
String foldVietnamese(String value) {
  var result = value.toLowerCase();
  const groups = {
    'a': 'àáạảãâầấậẩẫăằắặẳẵ',
    'e': 'èéẹẻẽêềếệểễ',
    'i': 'ìíịỉĩ',
    'o': 'òóọỏõôồốộổỗơờớợởỡ',
    'u': 'ùúụủũưừứựửữ',
    'y': 'ỳýỵỷỹ',
    'd': 'đ',
  };
  for (final entry in groups.entries) {
    result = result.replaceAll(RegExp('[${entry.value}]'), entry.key);
  }
  return result.replaceAll(RegExp(r'[\u0300-\u036f]'), '');
}
