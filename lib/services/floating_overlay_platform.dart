import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

abstract interface class FloatingOverlayPlatform {
  bool get isSupported;

  Stream<int> get stoppedProfileIds;

  Future<bool> hasPermission();

  Future<void> requestPermission();

  Future<void> start({required int profileId, required int startTimeMillis});

  Future<void> stop();
}

class MethodChannelFloatingOverlayPlatform implements FloatingOverlayPlatform {
  MethodChannelFloatingOverlayPlatform({
    MethodChannel? methodChannel,
    EventChannel? eventChannel,
  }) : _methodChannel =
           methodChannel ?? const MethodChannel('duty/floating_timer'),
       _eventChannel =
           eventChannel ?? const EventChannel('duty/floating_timer_events');

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;
  Stream<int>? _stoppedProfileIds;

  @override
  bool get isSupported => Platform.isAndroid;

  @override
  Stream<int> get stoppedProfileIds {
    if (!isSupported) {
      return const Stream<int>.empty();
    }
    return _stoppedProfileIds ??= _eventChannel
        .receiveBroadcastStream()
        .map((event) => (event as Map<Object?, Object?>)['profileId']! as int)
        .asBroadcastStream();
  }

  @override
  Future<bool> hasPermission() async {
    if (!isSupported) {
      return false;
    }
    return await _methodChannel.invokeMethod<bool>('hasOverlayPermission') ??
        false;
  }

  @override
  Future<void> requestPermission() async {
    if (!isSupported) {
      throw UnsupportedError('Floating timer overlays are Android-only.');
    }
    await _methodChannel.invokeMethod<void>('requestOverlayPermission');
  }

  @override
  Future<void> start({
    required int profileId,
    required int startTimeMillis,
  }) async {
    if (!isSupported) {
      throw UnsupportedError('Floating timer overlays are Android-only.');
    }
    await _methodChannel.invokeMethod<void>('startFloatingTimer', {
      'profileId': profileId,
      'startTimeMillis': startTimeMillis,
    });
  }

  @override
  Future<void> stop() async {
    if (!isSupported) {
      return;
    }
    await _methodChannel.invokeMethod<void>('stopFloatingTimer');
  }
}
