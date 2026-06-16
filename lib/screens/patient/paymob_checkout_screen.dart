import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../constants/app_constants.dart';

class PaymobCheckoutScreen extends StatefulWidget {
  final String checkoutUrl;

  const PaymobCheckoutScreen({
    super.key,
    required this.checkoutUrl,
  });

  @override
  State<PaymobCheckoutScreen> createState() => _PaymobCheckoutScreenState();
}

class _PaymobCheckoutScreenState extends State<PaymobCheckoutScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            setState(() {
              _isLoading = true;
            });
            _checkUrl(url);
          },
          onPageFinished: (String url) {
            setState(() {
              _isLoading = false;
            });
            _checkUrl(url);
          },
          onUrlChange: (UrlChange change) {
            if (change.url != null) {
              _checkUrl(change.url!);
            }
          },
          onNavigationRequest: (NavigationRequest request) {
            if (_checkUrl(request.url)) {
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.checkoutUrl));
  }

  /// Checks the URL for success/failure parameters from Paymob
  /// Returns [true] if a payment outcome was found and handled.
  bool _checkUrl(String url) {
    debugPrint("Paymob Webview URL: $url");
    final uri = Uri.parse(url);

    // Paymob redirect parameters: success=true or success=false
    if (uri.queryParameters.containsKey('success')) {
      final success = uri.queryParameters['success'] == 'true';
      if (success) {
        debugPrint("Payment success detected from URL query parameters.");
        Navigator.pop(context, true);
        return true;
      } else {
        debugPrint("Payment failure detected from URL query parameters.");
        Navigator.pop(context, false);
        return true;
      }
    }

    // Checking response codes if success parameter is absent
    if (uri.queryParameters.containsKey('txn_response_code')) {
      final responseCode = uri.queryParameters['txn_response_code'];
      // 'APPROVED' or '0' are standard success codes in Paymob integrations
      if (responseCode == 'APPROVED' || responseCode == '0') {
        debugPrint("Payment success detected from txn_response_code: $responseCode");
        Navigator.pop(context, true);
        return true;
      } else {
        debugPrint("Payment failure detected from txn_response_code: $responseCode");
        Navigator.pop(context, false);
        return true;
      }
    }

    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppConstants.backgroundColorDark : AppConstants.backgroundColorLight,
      appBar: AppBar(
        title: const Text('Secure Checkout'),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {
              // Confirm cancellation
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Cancel Payment?'),
                  content: const Text('Are you sure you want to cancel the checkout session?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('No'),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context); // Close dialog
                        Navigator.pop(context, false); // Cancel checkout
                      },
                      child: const Text('Yes, Cancel', style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppConstants.primaryColor),
              ),
            ),
        ],
      ),
    );
  }
}
