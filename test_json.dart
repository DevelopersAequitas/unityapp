import 'dart:convert';

void main() {
  String jsonStr = '''
  {
      "success": true,
      "message": "App configuration loaded successfully.",
      "data": {
          "colors": {
              "primary_color": "#d22dbf"
          }
      }
  }
  ''';
  
  var decoded = jsonDecode(jsonStr);
  print('decoded type: \${decoded.runtimeType}');
  
  if (decoded is Map<String, dynamic>) {
    print('is Map<String, dynamic> is true');
  } else {
    print('is Map<String, dynamic> is false');
  }
}
