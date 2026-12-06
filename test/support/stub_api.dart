import 'package:dio/dio.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/domain/models/token_pair.dart';

import '../api_client_test.dart' show MemoryStore;

/// One answer of the stubbed backend, wrapped in the BE envelope.
class StubReply {
  const StubReply(this.status, {this.data, this.errorCode});

  final int status;
  final Object? data;
  final String? errorCode;
}

/// A signed-in [ApiClient] whose requests never leave the test: each one is
/// recorded in [requests] and answered by [reply]. Status 400 and above
/// arrive as HTTP errors, the way Dio reports them from the real BE.
Future<ApiClient> stubApi(
  List<RequestOptions> requests,
  StubReply Function(RequestOptions request) reply, {
  MemoryStore? store,
}) async {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com/api/v1'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (request, handler) {
        requests.add(request);
        final answer = reply(request);
        final response = Response<dynamic>(
          requestOptions: request,
          statusCode: answer.status,
          data: {
            'status': answer.status,
            'data': answer.data,
            if (answer.errorCode != null) 'errorCode': answer.errorCode,
          },
        );
        if (answer.status >= 400) {
          handler.reject(
            DioException.badResponse(
              statusCode: answer.status,
              requestOptions: request,
              response: response,
            ),
          );
        } else {
          handler.resolve(response);
        }
      },
    ),
  );
  final api = ApiClient(store ?? MemoryStore(), dio: dio);
  await api.setSession(const TokenPair('access', 'refresh'));
  return api;
}
