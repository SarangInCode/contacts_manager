import 'package:dio/dio.dart';

import '../../../../core/error/failures.dart';

typedef Json = Map<String, dynamic>;

class ContactDto {
  const ContactDto({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.avatar,
  });

  factory ContactDto.fromJson(Json json) => ContactDto(
        id: json['id'] as int,
        name: '${json['firstName'] ?? ''} ${json['lastName'] ?? ''}'.trim(),
        email: json['email'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        avatar: json['image'] as String? ?? '',
      );

  final int id;
  final String name;
  final String email;
  final String phone;
  final String avatar;
}

class ContactApi {
  ContactApi(this._dio);
  final Dio _dio;

  Future<List<ContactDto>> fetchPage({required int skip, int limit = 20}) =>
      _guard(() async {
        final res = await _dio.get<Json>(
          '/users',
          queryParameters: {'limit': limit, 'skip': skip},
        );
        return _parseList(res.data!);
      });

  Future<List<ContactDto>> search(String query, {CancelToken? cancelToken}) =>
      _guard(() async {
        final res = await _dio.get<Json>(
          '/users/search',
          queryParameters: {'q': query},
          cancelToken: cancelToken,
        );
        return _parseList(res.data!);
      });

  Future<int> create(Json body) => _guard(() async {
        final res = await _dio.post<Json>('/users/add', data: body);
        return res.data!['id'] as int;
      });

  Future<void> update(int id, Json body) =>
      _guard(() => _dio.put<Json>('/users/$id', data: body));

  Future<void> delete(int id) =>
      _guard(() => _dio.delete<Json>('/users/$id'));

  List<ContactDto> _parseList(Json data) => (data['users'] as List)
      .map((e) => ContactDto.fromJson(e as Json))
      .toList();

  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) rethrow;
      if (e.response?.statusCode == 404) throw const NotFoundFailure();
      throw switch (e.type) {
        DioExceptionType.connectionError ||
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout =>
          const NetworkFailure(),
        _ => const ServerFailure(),
      };
    } on TypeError {
      throw const ServerFailure('Unexpected response from server');
    }
  }
}