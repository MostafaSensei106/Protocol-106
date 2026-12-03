import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../constants/api_header.dart';
import 'network_timeouts.dart';

abstract final class DioFactory {
  static Dio create({String baseUrl = AppConfig.serverUrl}) => Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: NetworkTimeouts.connect,
      receiveTimeout: NetworkTimeouts.receive,
      sendTimeout: NetworkTimeouts.send,
      headers: {ApiHeader.accept: ApiHeader.applicationJson},
    ),
  );
}
