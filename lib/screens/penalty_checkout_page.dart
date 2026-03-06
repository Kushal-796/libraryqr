import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:slide_to_act/slide_to_act.dart';
import 'package:intl/intl.dart';

class PenaltyCheckoutPage extends StatefulWidget {
  final String lendingRequestId;

  const PenaltyCheckoutPage({super.key, required this.lendingRequestId});

  @override
  State<PenaltyCheckoutPage> createState() => _PenaltyCheckoutPageState();
}

class _PenaltyCheckoutPageState extends State<PenaltyCheckoutPage> {
  late Razorpay _razorpay;
  DocumentSnapshot? lendingDetails;
  DocumentSnapshot? bookDetails;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
    _fetchDetails();
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  Future<void> _fetchDetails() async {
    try {
      final lendingDoc = await FirebaseFirestore.instance
          .collection('lending_requests')
          .doc(widget.lendingRequestId)
          .get();

      final bookId = lendingDoc['bookId'];
      final bookDoc = await FirebaseFirestore.instance.collection('books').doc(bookId).get();

      if (mounted) {
        setState(() {
          lendingDetails = lendingDoc;
          bookDetails = bookDoc;
        });
      }
    } catch (e) {
      debugPrint('Error fetching details: $e');
    }
  }

  Future<void> _startPayment() async {
    final amount = lendingDetails!['penaltyAmount'];
    final title = bookDetails!['title'];

    var options = {
      'key': 'rzp_test_R6gPVI3YsAgFBw',
      'amount': (amount * 100).toInt(),
      'name': 'Gen-Lib Penalty',
      'description': 'Payment for overdue "$title"',
      'prefill': {'contact': '', 'email': ''},
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      _showSnackBar("Could not open payment gateway");
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    try {
      await FirebaseFirestore.instance
          .collection('lending_requests')
          .doc(widget.lendingRequestId)
          .update({'isPaid': true});

      _showSnackBar("✅ Payment Successful!", isSuccess: true);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _showSnackBar("Error updating payment status");
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    _showSnackBar("❌ Payment Failed. Please try again.");
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    _showSnackBar("Selected Wallet: ${response.walletName}");
  }

  void _showSnackBar(String msg, {bool isSuccess = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isSuccess ? const Color(0xFF00253A) : Colors.redAccent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3FAF8),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF00253A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Checkout',
          style: TextStyle(color: Color(0xFF00253A), fontWeight: FontWeight.w900),
        ),
        centerTitle: true,
      ),
      body: (lendingDetails == null || bookDetails == null)
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00253A)))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 8))
                      ],
                    ),
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: bookDetails!['imageUrl'] != null && bookDetails!['imageUrl'].toString().isNotEmpty
                              ? Image.network(bookDetails!['imageUrl'], height: 180, width: 130, fit: BoxFit.cover)
                              : Container(height: 180, width: 130, color: Colors.grey[100], child: const Icon(Icons.book, size: 40, color: Colors.grey)),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          bookDetails!['title'],
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF00253A)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "by ${bookDetails!['author']}",
                          style: const TextStyle(fontSize: 14, color: Colors.black54, fontWeight: FontWeight.w500),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Divider(),
                        ),
                        _buildRow("Fine Amount", "₹${lendingDetails!['penaltyAmount']}", isBold: true),
                        const SizedBox(height: 12),
                        _buildRow("Lended On", DateFormat('MMM d, yyyy').format((lendingDetails!['timestamp'] as Timestamp).toDate())),
                        const SizedBox(height: 12),
                        _buildRow("Payment Mode", "Digital Checkout"),
                        const SizedBox(height: 30),
                        SlideAction(
                          outerColor: const Color(0xFF00253A),
                          innerColor: Colors.white,
                          elevation: 0,
                          sliderButtonIcon: const Icon(Icons.lock_rounded, color: Color(0xFF00253A)),
                          text: 'Slide to Pay ₹${lendingDetails!['penaltyAmount']}',
                          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                          onSubmit: _startPayment,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.security_rounded, size: 16, color: Colors.grey),
                      SizedBox(width: 8),
                      Text("Secure SSL Encrypted Payment", style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.w500)),
        Text(value, style: TextStyle(color: const Color(0xFF00253A), fontWeight: isBold ? FontWeight.w900 : FontWeight.w700, fontSize: isBold ? 18 : 14)),
      ],
    );
  }
}
