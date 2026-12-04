import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/constants/app_sizes.dart';

/// Dedicated client Maptiles token, never the backend REST secret.
const _maptilesKey = String.fromEnvironment('GOONG_MAPTILES_KEY');

bool validMapPoint(double? lat, double? lng) =>
    lat != null &&
    lng != null &&
    lat.isFinite &&
    lng.isFinite &&
    lat.abs() <= 90 &&
    lng.abs() <= 180;
bool get _configured =>
    RegExp(r'^[A-Za-z0-9_-]{1,256}$').hasMatch(_maptilesKey);
bool get _supported =>
    !kIsWeb &&
    const {TargetPlatform.android, TargetPlatform.iOS}
        .contains(defaultTargetPlatform);

class GoongMapPreview extends StatefulWidget {
  const GoongMapPreview(
      {super.key, required this.latitude, required this.longitude});
  final double? latitude, longitude;
  @override
  State<GoongMapPreview> createState() => _GoongMapPreviewState();
}

class _GoongMapPreviewState extends State<GoongMapPreview> {
  WebViewController? _web;
  bool _loading = false, _failed = false;
  @override
  void didUpdateWidget(covariant GoongMapPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.latitude != widget.latitude ||
        oldWidget.longitude != widget.longitude) {
      _web = null;
      _loading = false;
      _failed = false;
    }
  }

  Future<void> _open() async {
    if (!_configured ||
        !_supported ||
        !validMapPoint(widget.latitude, widget.longitude) ||
        _loading) {
      return;
    }
    final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
                title: const Text(AppStrings.goongPreview),
                content: const Text(AppStrings.goongConsent),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text(AppStrings.cancel)),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text(AppStrings.goongPreview))
                ]));
    if (!mounted || accepted != true) return;
    final point = jsonEncode([widget.longitude, widget.latitude]);
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final web = WebViewController();
      await web.setJavaScriptMode(JavaScriptMode.unrestricted);
      await web.setNavigationDelegate(NavigationDelegate(
          onNavigationRequest: (request) => request.url == 'about:blank' ||
                  request.url.startsWith('data:text/html')
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
          onWebResourceError: (error) {
            if (mounted && error.isForMainFrame == true) {
              setState(() {
                _failed = true;
                _loading = false;
              });
            }
          }));
      await web.addJavaScriptChannel('MapStatus', onMessageReceived: (message) {
        if (!mounted) return;
        if (message.message == 'ready' || message.message == 'error') {
          setState(() {
            _loading = false;
            _failed = message.message == 'error';
          });
        }
      });
      if (!mounted) return;
      setState(() => _web = web);
      await web
          .loadHtmlString('''<!doctype html><html><head><meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'unsafe-inline' https://cdn.jsdelivr.net; style-src 'unsafe-inline' https://cdn.jsdelivr.net; connect-src https://*.goong.io; img-src https://*.goong.io data: blob:; font-src https://*.goong.io; worker-src blob:; child-src blob:">
<link href="https://cdn.jsdelivr.net/npm/@goongmaps/goong-js@1.0.9/dist/goong-js.css" rel="stylesheet">
<script src="https://cdn.jsdelivr.net/npm/@goongmaps/goong-js@1.0.9/dist/goong-js.js"></script>
<style>html,body,#map{margin:0;width:100%;height:100%;}</style></head><body><div id="map"></div><script>
try {
goongjs.accessToken=${jsonEncode(_maptilesKey)};
const point=$point;
const map=new goongjs.Map({container:"map",style:"https://tiles.goong.io/assets/goong_map_web.json",center:point,zoom:15,interactive:false});
new goongjs.Marker().setLngLat(point).addTo(map);
map.on("load",()=>MapStatus.postMessage("ready"));
map.on("error",()=>MapStatus.postMessage("error"));
setTimeout(()=>{if(!map.loaded())MapStatus.postMessage("error");},15000);
} catch(e) {MapStatus.postMessage("error");}
</script></body></html>''');
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!validMapPoint(widget.latitude, widget.longitude)) {
      return const SizedBox.shrink();
    }
    if (!_configured || !_supported) {
      return const Text(AppStrings.goongUnavailable);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_web != null && !_failed)
        SizedBox(
            height: AppSizes.mapPreviewHeight,
            child: WebViewWidget(controller: _web!)),
      if (_loading) const LinearProgressIndicator(),
      if (_failed) const Text(AppStrings.mapError),
      if (_web == null || _failed)
        OutlinedButton.icon(
            onPressed: _loading ? null : _open,
            icon: const Icon(Icons.map),
            label: const Text(AppStrings.goongPreview)),
    ]);
  }
}
