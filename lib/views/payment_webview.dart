import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class PaymentWebView extends StatefulWidget {
  final String invoiceUrl;
  final String? invoiceId;

  const PaymentWebView({super.key, required this.invoiceUrl, this.invoiceId});

  @override
  State<PaymentWebView> createState() => _PaymentWebViewState();
}

class _PaymentWebViewState extends State<PaymentWebView> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _isError = false;
  String? _errorMessage;

  static const String baseDomain = "xendit-server.vercel.app";
  static const String invoiceStatusEndpointBase =
      "https://xendit-server.vercel.app/invoice-status";

  Timer? _pollTimer;
  bool _isPolling = false;

  @override
  void initState() {
    super.initState();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) async {
            if (!mounted) return;
            setState(() => _isLoading = true);
            debugPrint("[WebView] onPageStarted: $url");

            final uri = Uri.tryParse(url);
            if (uri == null) return;

            if (uri.host == baseDomain) {
              final path = uri.path.toLowerCase();
              if (path.contains("/success")) {
                if (mounted) Navigator.pop(context, true);
                return;
              } else if (path.contains("/failed")) {
                if (mounted) Navigator.pop(context, false);
                return;
              }
            }

            final invoiceIdFromQuery = uri.queryParameters['invoice_id'];
            final invoiceId = invoiceIdFromQuery ?? widget.invoiceId;
            if (invoiceId != null && !_isPolling) {
              _isPolling = true;
              final status = await _checkInvoiceStatus(invoiceId);
              _isPolling = false;
              debugPrint("[WebView] Polled invoice status: $status");
              if (!mounted) return;
              if (status == 'PAID') {
                Navigator.pop(context, true);
                return;
              } else if (status == 'FAILED' || status == 'EXPIRED') {
                Navigator.pop(context, false);
                return;
              }
              _startBackgroundPolling(invoiceId);
            }
          },
          onPageFinished: (String url) {
            if (!mounted) return;
            setState(() => _isLoading = false);
            debugPrint("[WebView] onPageFinished: $url");
          },
          onWebResourceError: (WebResourceError error) async {
            debugPrint("[WebView] onWebResourceError: ${error.description}");
            if (!mounted) return;
            setState(() {
              _isError = true;
              _isLoading = false;
              _errorMessage = "Gagal memuat halaman: ${error.description}";
            });
          },
        ),
      );

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final uri = Uri.parse(widget.invoiceUrl);
        await _controller.loadRequest(uri);
      } catch (e) {
        debugPrint("[WebView] loadRequest failed: $e");
        if (!mounted) return;
        setState(() {
          _isError = true;
          _isLoading = false;
          _errorMessage = "Tidak dapat membuka halaman pembayaran: $e";
        });
      }
    });
  }

  Future<String?> _checkInvoiceStatus(String invoiceId) async {
    try {
      final url = Uri.parse('$invoiceStatusEndpointBase/$invoiceId');
      final resp = await http.get(url).timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final status = data['status']?.toString().toUpperCase();
        return status;
      } else {
        debugPrint('[checkInvoiceStatus] non-200: ${resp.statusCode}');
        return null;
      }
    } catch (e) {
      debugPrint('[checkInvoiceStatus] error: $e');
      return null;
    }
  }

  void _startBackgroundPolling(String invoiceId) {
    if (_pollTimer != null) return;

    _pollTimer = Timer.periodic(const Duration(seconds: 6), (timer) async {
      if (!mounted) {
        timer.cancel();
        _pollTimer = null;
        return;
      }
      final status = await _checkInvoiceStatus(invoiceId);
      debugPrint('[BackgroundPolling] status=$status');
      if (status == 'PAID') {
        timer.cancel();
        _pollTimer = null;
        if (mounted) Navigator.pop(context, true);
      } else if (status == 'FAILED' || status == 'EXPIRED') {
        timer.cancel();
        _pollTimer = null;
        if (mounted) Navigator.pop(context, false);
      }
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Selesaikan Pembayaran"),
        backgroundColor: Color(0xFFFB6F92),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          if (!_isError) WebViewWidget(controller: _controller),
          if (_isError) _buildErrorView(),
          if (_isLoading) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 64),
            const SizedBox(height: 16),
            Text(
              _errorMessage ?? "Gagal memuat halaman pembayaran.",
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () async {
                final uri = Uri.tryParse(widget.invoiceUrl);
                if (uri != null && await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                } else {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Tidak dapat membuka browser eksternal."),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.open_in_browser),
              label: const Text("Buka di Browser"),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                if (mounted) Navigator.pop(context, false);
              },
              icon: const Icon(Icons.close),
              label: const Text("Batal"),
            ),
          ],
        ),
      ),
    );
  }
}
