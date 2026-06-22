import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'theme_controller.dart';
import 'order_history_screen.dart';

class EstimateScreen extends StatefulWidget {

  final String orderId;
  final String userId;
  final List<dynamic> scrapItems;

  const EstimateScreen({
    super.key,
    required this.orderId,
    required this.userId,
    required this.scrapItems,
  });

  @override
  State<EstimateScreen> createState() =>
      _EstimateScreenState();
}

class _EstimateScreenState
    extends State<EstimateScreen> {

  final TextEditingController
      finalPriceController =
      TextEditingController();

  // ───────── COLORS ─────────
  static const _navy =
      Color(0xFF0B132B);

  static const _green =
      Color(0xFF10B981);

  static const _surface =
      Color(0xFF162032);

  // ───────── OTP ─────────
  final TextEditingController
      otpController =
      TextEditingController();

  bool isVerifying = false;

  // ───────── ESTIMATION ─────────
  final List<TextEditingController>
      weightControllers = [];

  final List<String>
      selectedQuality = [];

  double totalWeight = 0;

  double totalPrice = 0;

  final Map<String, double>
      qualityMultiplier = {

    'Excellent': 1.2,
    'Good': 1.0,
    'Average': 0.8,
    'Poor': 0.5,
  };

  @override
  void initState() {
    super.initState();

    for (int i = 0;
        i < widget.scrapItems.length;
        i++) {

      weightControllers
          .add(TextEditingController());

      selectedQuality.add('Good');
    }
  }

  @override
  void dispose() {

    otpController.dispose();

    finalPriceController.dispose();

    for (var controller
        in weightControllers) {

      controller.dispose();
    }

    super.dispose();
  }

  // ───────── CALCULATE TOTALS ─────────
  void _calculateTotals() {

    double weight = 0;

    double price = 0;

    for (int i = 0;
        i < widget.scrapItems.length;
        i++) {

      final dynamic item =
          widget.scrapItems[i];

      double pricePerKg = 10;

      if (item is Map) {

       pricePerKg =
           double.tryParse(
             item['pricePerUnit']
                 .toString(),
           ) ??
           10;
      }

      final enteredWeight =
          double.tryParse(
                weightControllers[i].text,
              ) ??
              0;

      final multiplier =
          qualityMultiplier[
                selectedQuality[i]
              ] ??
              1.0;

      final itemPrice =
          enteredWeight *
              pricePerKg *
              multiplier;

      weight += enteredWeight;

      price += itemPrice;
    }

    setState(() {

      totalWeight = weight;

      totalPrice = price;
    });
  }

  // ───────── SEND ESTIMATE ─────────
 Future<void> _sendEstimate() async {

   try {

    await FirebaseFirestore.instance
        .collection('pickups')
        .doc(widget.orderId)
        .update({

      'estimateSent': true,

      'status': 'Estimate Sent',

      'finalWeight':
          totalWeight,

      'quality':
          selectedQuality,

      'finalPrice':
          double.tryParse(
            finalPriceController.text,
          ) ?? 0,

         'status':
             'Estimate Sent',
       });

     print("Pickup Updated");

     print(widget.userId);

     print("Sending Notification");

     await FirebaseFirestore.instance

         .collection('notifications')

         .doc(widget.userId)

         .collection('userNotifications')

         .add({

       'title':
           'Waste Estimate Ready',

       'description':
           'Your waste estimate is ready. Please Accept or Decline the final price.',

       'timestamp':
           Timestamp.now(),

       'type': 'estimate',

       'pickupId':
           widget.orderId,

       'read': false,
     });

     print("Notification Sent");

     if (mounted) {

       ScaffoldMessenger.of(context)
           .showSnackBar(

         const SnackBar(
           content: Text(
             'Estimate Sent Successfully',
           ),
         ),
       );


     }

   } catch (e) {

     print(e);

     ScaffoldMessenger.of(context)
         .showSnackBar(

       SnackBar(
         content: Text(
           e.toString(),
         ),
       ),
     );
   }
 }

  // ───────── VERIFY OTP ─────────
  Future<void> _verifyOtp() async {

    if (otpController.text
        .trim()
        .isEmpty) {

      ScaffoldMessenger.of(context)
          .showSnackBar(

        const SnackBar(
          content: Text('Enter OTP'),
        ),
      );

      return;
    }

    setState(() {
      isVerifying = true;
    });

    try {

      final doc =
          await FirebaseFirestore
              .instance
              .collection('pickups')
              .doc(widget.orderId)
              .get();

      final data = doc.data();

      if (data == null) return;

      final firestoreOtp =
          data['pickupOtp']
              .toString();

      if (otpController.text.trim()
          != firestoreOtp) {

        ScaffoldMessenger.of(context)
            .showSnackBar(

          const SnackBar(
            content: Text(
              'Invalid OTP',
            ),
          ),
        );

        setState(() {
          isVerifying = false;
        });

        return;
      }

     await FirebaseFirestore.instance
         .collection('pickups')
         .doc(widget.orderId)
         .update({

       'status': 'Completed',

       'completedAt':
           FieldValue.serverTimestamp(),

       'finalWeight':
           totalWeight,

       'quality':
           selectedQuality,

       'finalPrice':
           double.tryParse(
             finalPriceController.text,
           ) ?? 0,
     });

     print("Pickup Updated");

      if (mounted) {

        ScaffoldMessenger.of(context)
            .showSnackBar(

          const SnackBar(
            content:
                Text('Order Completed'),
          ),
        );
         // ✅ ADD HERE
          Navigator.pushAndRemoveUntil(

            context,

            MaterialPageRoute(

              builder: (context) =>
                   OrderHistoryScreen(),
            ),

            (route) => false,
          );
        }






    } catch (e) {

      ScaffoldMessenger.of(context)
          .showSnackBar(

        SnackBar(
          content: Text(e.toString()),
        ),
      );
    }

    setState(() {
      isVerifying = false;
    });
  }

  @override
  Widget build(BuildContext context) {

    return ValueListenableBuilder(

      valueListenable: isDarkMode,

      builder:
          (context, value, child) {

        final isDark = value;

        return Scaffold(

          backgroundColor:
              isDark
                  ? _navy
                  : const Color(
                      0xFFEDF4F0),

          body: Column(

            children: [

              _buildHeader(
                context,
                isDark,
              ),

              Expanded(

                child: ListView(

                  physics:
                      const BouncingScrollPhysics(),

                  padding:
                      const EdgeInsets.fromLTRB(
                    20,
                    20,
                    20,
                    40,
                  ),

                  children: [

                    ...List.generate(

                      widget.scrapItems.length,

                      (index) {

                        final item =
                            widget
                                .scrapItems[index];

                        return _buildItemCard(

                          isDark: isDark,

                          item: item,

                          index: index,
                        );
                      },
                    ),

                    const SizedBox(height: 24),

                    _buildSummaryCard(isDark),
                    const SizedBox(height: 20),

                    Container(

                      padding: const EdgeInsets.all(18),

                      decoration: BoxDecoration(

                        color:
                            isDark
                                ? _surface
                                : Colors.white,

                        borderRadius:
                            BorderRadius.circular(22),

                        border: Border.all(

                          color:
                              isDark
                                  ? Colors.white12
                                  : _green.withAlpha(40),
                        ),
                      ),

                      child: Column(

                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [

                          Text(

                            'Final Price',

                            style: TextStyle(

                              fontSize: 18,

                              fontWeight:
                                  FontWeight.bold,

                              color:
                                  isDark
                                      ? Colors.white
                                      : _navy,
                            ),
                          ),

                          const SizedBox(height: 16),

                          TextFormField(

                            controller:
                                finalPriceController,

                            keyboardType:
                                TextInputType.number,

                            style: TextStyle(
                              color:
                                  isDark
                                      ? Colors.white
                                      : Colors.black,
                            ),

                            decoration: InputDecoration(

                              hintText:
                                  'Enter Final Amount',

                              prefixText: '₹ ',

                              filled: true,

                              fillColor:
                                  isDark
                                      ? _navy
                                      : Colors.grey.shade100,

                              border: OutlineInputBorder(

                                borderRadius:
                                    BorderRadius.circular(
                                        16),

                                borderSide:
                                    BorderSide.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    FutureBuilder<DocumentSnapshot>(
  future: FirebaseFirestore.instance
      .collection('pickups')
      .doc(widget.orderId)
      .get(),
  builder: (context, snapshot) {

    if (!snapshot.hasData) {
      return _buildSendButton(isDark);
    }

    final data =
        snapshot.data!.data()
            as Map<String, dynamic>?;

    if (data == null) {
      return _buildSendButton(isDark);
    }

    if (data['status'] == 'Declined') {
      return const SizedBox.shrink();
    }

    return _buildSendButton(isDark);
  },
),

const SizedBox(height: 24),
                    FutureBuilder<DocumentSnapshot>(

                      future: FirebaseFirestore.instance
                          .collection('pickups')
                          .doc(widget.orderId)
                          .get(),

                      builder: (context, snapshot) {

                        if (!snapshot.hasData) {
                          return const SizedBox.shrink();
                        }

                        final data =
                            snapshot.data!.data()
                                as Map<String, dynamic>?;

                        if (data == null) {
                          return const SizedBox.shrink();
                        }

                        if (data['status'] !=
                            'Declined') {

                          return const SizedBox.shrink();
                        }

                        return Container(

                          margin:
                              const EdgeInsets.only(
                            bottom: 20,
                          ),

                          padding:
                              const EdgeInsets.all(16),

                          decoration: BoxDecoration(

                            color:
                                Colors.red.withOpacity(
                              0.1,
                            ),

                            borderRadius:
                                BorderRadius.circular(
                              14,
                            ),

                            border: Border.all(
                              color: Colors.red,
                            ),
                          ),

                          child: const Row(

                            children: [

                              Icon(
                                Icons.cancel,
                                color: Colors.red,
                              ),

                              SizedBox(width: 10),

                              Expanded(

                                child: Text(

                                  'Estimate Declined by User',

                                  style: TextStyle(

                                    color: Colors.red,

                                    fontWeight:
                                        FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),

                    _buildOtpCard(isDark),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ───────── HEADER ─────────
  Widget _buildHeader(
      BuildContext context,
      bool isDark) {

    return Container(

      padding:
          const EdgeInsets.fromLTRB(
        8,
        56,
        20,
        20,
      ),

      decoration: BoxDecoration(

        gradient:
            isDark

                ? const LinearGradient(
                    colors: [
                      Color(0xFF0B132B),
                      Color(0xFF0D1F3C),
                    ],
                  )

                : const LinearGradient(
                    colors: [
                      Color(0xFF003856),
                      _green,
                    ],
                  ),

        borderRadius:
            const BorderRadius.only(

          bottomLeft:
              Radius.circular(36),

          bottomRight:
              Radius.circular(36),
        ),
      ),

      child: Row(

        children: [

          IconButton(

            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
            ),

            onPressed: () {
              Navigator.pop(context);
            },
          ),

          const SizedBox(width: 4),

          const Text(

            'Waste Estimate',

            style: TextStyle(

              color: Colors.white,

              fontSize: 22,

              fontWeight: FontWeight.w900,

              fontFamily:
                  'RedHatDisplay',
            ),
          ),
        ],
      ),
    );
  }

  // ───────── ITEM CARD ─────────
  Widget _buildItemCard({
    required bool isDark,
    required dynamic item,
    required int index,
  }) {

    final dynamic scrapItem = item;

    String itemName = 'Unknown';

    double pricePerKg = 10;

    String unit = 'kg';

    if (scrapItem is Map) {

      itemName =
          scrapItem['itemName']
              ?.toString() ??
              'Unknown';

      pricePerKg =
          double.tryParse(
            scrapItem['pricePerUnit']
                .toString(),
          ) ??
          10;

      unit =
          scrapItem['unit']
              ?.toString() ??
              'kg';

    } else {

      itemName =
          scrapItem.toString();
    }

    return Container(

      margin:
          const EdgeInsets.only(
              bottom: 18),

      padding:
          const EdgeInsets.all(20),

      decoration: BoxDecoration(

        color:
            isDark
                ? _surface
                : Colors.white,

        borderRadius:
            BorderRadius.circular(22),

        border: Border.all(

          color:
              isDark
                  ? Colors.white12
                  : _green.withAlpha(
                      40),
        ),
      ),

      child: Column(

        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          Text(

            itemName,

            style: TextStyle(

              fontSize: 18,

              fontWeight:
                  FontWeight.bold,

              color:
                  isDark
                      ? Colors.white
                      : const Color(
                          0xFF0B132B),

              fontFamily:
                  'RedHatDisplay',
            ),
          ),

          const SizedBox(height: 6),

          Text(

            '₹$pricePerKg / $unit',

            style: TextStyle(

              color:
                  isDark
                      ? Colors.white54
                      : Colors.black54,

              fontFamily:
                  'RedHatDisplay',
            ),
          ),

          const SizedBox(height: 20),

          TextField(

            controller:
                weightControllers[index],

            keyboardType:
                TextInputType.number,

            onChanged: (value) {
              _calculateTotals();
            },

            decoration: InputDecoration(

              labelText:
                  'Enter Weight',

              suffixText: unit,

              border:
                  OutlineInputBorder(

                borderRadius:
                    BorderRadius.circular(
                        16),
              ),
            ),
          ),

          const SizedBox(height: 18),

          DropdownButtonFormField<String>(

            value:
                selectedQuality[index],

            decoration: InputDecoration(

              labelText:
                  'Select Quality',

              border:
                  OutlineInputBorder(

                borderRadius:
                    BorderRadius.circular(
                        16),
              ),
            ),

            items: [

              'Excellent',
              'Good',
              'Average',
              'Poor',

            ].map((quality) {

              return DropdownMenuItem(

                value: quality,

                child: Text(quality),
              );

            }).toList(),

            onChanged: (value) {

              selectedQuality[index] =
                  value!;

              _calculateTotals();
            },
          ),
        ],
      ),
    );
  }

  // ───────── SUMMARY ─────────
  Widget _buildSummaryCard(bool isDark) {

    return Container(

      padding:
          const EdgeInsets.all(22),

      decoration: BoxDecoration(

        color:
            isDark
                ? _surface
                : Colors.white,

        borderRadius:
            BorderRadius.circular(24),
      ),

      child: Column(

        children: [

          _summaryRow(
            title: 'Total Weight',
            value:
                '${totalWeight.toStringAsFixed(2)} kg',
            isDark: isDark,
          ),

          const SizedBox(height: 14),

          _summaryRow(
           title: 'Estimated Price',
            value:
                '₹${totalPrice.toStringAsFixed(2)}',
            isDark: isDark,
            isPrice: true,
          ),
        ],
      ),
    );
  }

  Widget _summaryRow({
    required String title,
    required String value,
    required bool isDark,
    bool isPrice = false,
  }) {

    return Row(

      mainAxisAlignment:
          MainAxisAlignment.spaceBetween,

      children: [

        Text(

          title,

          style: TextStyle(

            fontSize: 15,

            color:
                isDark
                    ? Colors.white54
                    : Colors.black54,
          ),
        ),

        Text(

          value,

          style: TextStyle(

            fontSize: 18,

            fontWeight:
                FontWeight.bold,

            color:
                isPrice
                    ? _green
                    : (isDark
                        ? Colors.white
                        : Colors.black),
          ),
        ),
      ],
    );
  }

  // ───────── SEND BUTTON ─────────
  Widget _buildSendButton(bool isDark) {

    return GestureDetector(

      onTap: _sendEstimate,

      child: Container(

        padding:
            const EdgeInsets.symmetric(
          vertical: 18,
        ),

        decoration: BoxDecoration(

          gradient:
              const LinearGradient(

            colors: [
              Color(0xFF10B981),
              Color(0xFF059669),
            ],
          ),

          borderRadius:
              BorderRadius.circular(18),
        ),

        child: const Row(

          mainAxisAlignment:
              MainAxisAlignment.center,

          children: [

            Icon(
              Icons.send_rounded,
              color: Colors.white,
            ),

            SizedBox(width: 10),

            Text(

              'Send Estimate',

              style: TextStyle(

                color: Colors.white,

                fontSize: 16,

                fontWeight:
                    FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────── OTP CARD ─────────
  Widget _buildOtpCard(bool isDark) {

    return Container(

      padding:
          const EdgeInsets.all(20),

      decoration: BoxDecoration(

        color:
            isDark
                ? _surface
                : Colors.white,

        borderRadius:
            BorderRadius.circular(24),
      ),

      child: Column(

        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          const Text(

            'OTP Verification',

            style: TextStyle(

              fontSize: 18,

              fontWeight:
                  FontWeight.bold,
            ),
          ),

          const SizedBox(height: 18),

          TextField(

            controller:
                otpController,

            keyboardType:
                TextInputType.number,

            decoration: InputDecoration(

              labelText:
                  'Enter OTP',

              border:
                  OutlineInputBorder(

                borderRadius:
                    BorderRadius.circular(
                        16),
              ),
            ),
          ),

          const SizedBox(height: 18),

          SizedBox(

            width: double.infinity,

            child: ElevatedButton(

              onPressed:
                  isVerifying
                      ? null
                      : _verifyOtp,

              style:
                  ElevatedButton.styleFrom(

                backgroundColor:
                    _green,

                padding:
                    const EdgeInsets.symmetric(
                  vertical: 16,
                ),

                shape:
                    RoundedRectangleBorder(

                  borderRadius:
                      BorderRadius.circular(
                          16),
                ),
              ),

              child:
                  isVerifying

                      ? const CircularProgressIndicator(
                          color: Colors.white,
                        )

                      : const Text(

                          'Verify OTP',

                          style: TextStyle(

                            fontWeight:
                                FontWeight.bold,

                            fontSize: 16,
                          ),
                        ),
            ),
          ),
        ],
      ),
    );
  }
}