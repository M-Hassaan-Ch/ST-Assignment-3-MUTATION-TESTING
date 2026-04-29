import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:webview_flutter/webview_flutter.dart';

/// A Flutter widget that renders a Three.js 3D scene inside a WebView.
///
/// Provides Dart methods to control the scene: load body model,
/// load/show/hide wardrobe items, etc. The Three.js scene uses
/// skeleton retargeting so items auto-align on the body.
class ThreeJSModelViewer extends StatefulWidget {
  /// Callback when the base body model finishes loading.
  final VoidCallback? onBaseModelLoaded;

  /// Callback when a wardrobe item finishes loading.
  /// Receives the item ID and whether loading was successful.
  final void Function(String itemId, bool success)? onItemLoaded;

  /// Background color for the 3D scene.
  final Color backgroundColor;

  const ThreeJSModelViewer({
    super.key,
    this.onBaseModelLoaded,
    this.onItemLoaded,
    this.backgroundColor = Colors.white,
  });

  @override
  State<ThreeJSModelViewer> createState() => ThreeJSModelViewerState();
}

class ThreeJSModelViewerState extends State<ThreeJSModelViewer> {
  late final WebViewController _controller;
  bool _isReady = false;
  bool _isLoading = true;

  // Queue of JS calls to execute once the page is loaded
  final List<String> _pendingCalls = [];

  @override
  void initState() {
    super.initState();
    _initWebView();
  }

  Future<void> _initWebView() async {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(widget.backgroundColor)
      ..addJavaScriptChannel(
        'FlutterChannel',
        onMessageReceived: _handleJSMessage,
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            setState(() {
              _isReady = true;
              _isLoading = false;
            });

            // Set background color
            final hex = _colorToHex(widget.backgroundColor);
            _runJS('setBackgroundColor("$hex")');

            // Execute any pending calls
            for (final js in _pendingCalls) {
              _controller.runJavaScript(js);
            }
            _pendingCalls.clear();
          },
        ),
      )
      ..setOnConsoleMessage((message) {
        debugPrint('[WebView] ${message.message}');
      });

    // Load the HTML from assets
    try {
      final htmlContent = await rootBundle.loadString('assets/web/threejs_viewer.html');
      await _controller.loadHtmlString(htmlContent);
    } catch (e) {
      debugPrint('Error loading Three.js viewer HTML: $e');
      setState(() => _isLoading = false);
    }
  }

  void _handleJSMessage(JavaScriptMessage message) {
    try {
      final data = json.decode(message.message);
      final type = data['type'] as String?;

      switch (type) {
        case 'baseModelLoaded':
          if (data['success'] == true) {
            widget.onBaseModelLoaded?.call();
          }
          break;
        case 'itemLoaded':
          final itemId = data['itemId'] as String? ?? '';
          final success = data['success'] as bool? ?? false;
          widget.onItemLoaded?.call(itemId, success);
          break;
      }
    } catch (e) {
      debugPrint('Error handling JS message: $e');
    }
  }

  /// Runs JavaScript on the WebView. If the page isn't ready yet,
  /// queues the call for later execution.
  void _runJS(String js) {
    if (_isReady) {
      _controller.runJavaScript(js);
    } else {
      _pendingCalls.add(js);
    }
  }

  // ─── Public API ─────────────────────────────────────────────────

  /// Loads the base human body model from a signed URL.
  void loadBaseModel(String url) {
    _runJS('loadBaseModel("${_escapeJS(url)}")');
  }

  /// Loads a wardrobe item from a signed URL with skeleton retargeting.
  void loadItem(String itemId, String modelUrl) {
    _runJS('loadItem("${_escapeJS(itemId)}", "${_escapeJS(modelUrl)}")');
  }

  /// Shows a previously loaded item.
  void showItem(String itemId) {
    _runJS('showItem("${_escapeJS(itemId)}")');
  }

  /// Hides an item without removing it from memory.
  void hideItem(String itemId) {
    _runJS('hideItem("${_escapeJS(itemId)}")');
  }

  /// Fully removes an item from the scene and frees its resources.
  void removeItem(String itemId) {
    _runJS('removeItem("${_escapeJS(itemId)}")');
  }

  /// Removes all wardrobe items from the scene.
  void removeAllItems() {
    _runJS('removeAllItems()');
  }

  /// Sets the scene background color.
  void setBackgroundColor(Color color) {
    _runJS('setBackgroundColor("${_colorToHex(color)}")');
  }

  /// Enables or disables auto-rotation of the model.
  void setAutoRotate(bool enabled) {
    _runJS('setAutoRotate($enabled)');
  }

  // ─── Helpers ────────────────────────────────────────────────────

  String _colorToHex(Color color) {
    final r = (color.r * 255).round();
    final g = (color.g * 255).round();
    final b = (color.b * 255).round();
    return '#${r.toRadixString(16).padLeft(2, '0')}'
        '${g.toRadixString(16).padLeft(2, '0')}'
        '${b.toRadixString(16).padLeft(2, '0')}';
  }

  String _escapeJS(String input) {
    return input
        .replaceAll('\\', '\\\\')
        .replaceAll('"', '\\"')
        .replaceAll("'", "\\'")
        .replaceAll('\n', '\\n');
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        WebViewWidget(controller: _controller),
        if (_isLoading)
          Container(
            color: widget.backgroundColor,
            child: const Center(
              child: CircularProgressIndicator(),
            ),
          ),
      ],
    );
  }
}
