import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import 'order_details_screen.dart';
import 'theme_controller.dart';
import '../widgets/custom_bottom_navbar.dart';
import 'dashboard_screen.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF0B132B);
    const green = Color(0xFF10B981);

    return ValueListenableBuilder(
      valueListenable: isDarkMode,
      builder: (context, value, child) {
        final bool isDark = value;

        final bgColor = isDark
            ? navy
            : const Color(0xFFF4F7F5);

        final textColor = isDark
            ? Colors.white
            : navy;

        final subtextColor = isDark
            ? Colors.white70
            : Colors.black87;

        return DefaultTabController(
          length: 3,
          child: Scaffold(
            backgroundColor: bgColor,
            bottomNavigationBar:
                const CustomBottomNavBar(
              currentIndex: 0,
            ),
            body: SafeArea(
              child: Column(
                children: [

                  // HEADER
                  _buildHeader(context, isDark),

                  // TAB CONTENT
                  Expanded(
                    child: TabBarView(
                      physics:
                          const BouncingScrollPhysics(),
                      children: [

                        // PENDING
                        _buildOrdersList(
                          context: context,
                          status: 'Pending',
                          buttonText: 'Accept',
                          nextStatus: 'Confirmed',
                          isDark: isDark,
                          textColor: textColor,
                          subtextColor:
                              subtextColor,
                        ),

                        // CONFIRMED
                        _buildOrdersList(
                          context: context,
                          status: 'Confirmed',
                          buttonText:
                              'Start Pickup',
                          nextStatus:
                              'Out-for-Pickup',
                          isDark: isDark,
                          textColor: textColor,
                          subtextColor:
                              subtextColor,
                        ),

                        // PICKUP
                        _buildOrdersList(
                          context: context,
                          status:
                              'Out-for-Pickup',
                          buttonText:
                              'View Details',
                          nextStatus: '',
                          isDark: isDark,
                          textColor: textColor,
                          subtextColor:
                              subtextColor,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // HEADER
  Widget _buildHeader(
      BuildContext context,
      bool isDark) {
    const navy = Color(0xFF0B132B);
    const green = Color(0xFF10B981);

    return Container(
      padding:
          const EdgeInsets.symmetric(
        vertical: 14,
      ),
      decoration: BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                colors: [
                  navy,
                  Color(0xFF0D1F3C)
                ],
              )
            : const LinearGradient(
                colors: [
                  Color(0xFF003856),
                  green
                ],
              ),
        borderRadius:
            const BorderRadius.only(
          bottomLeft: Radius.circular(35),
          bottomRight:
              Radius.circular(35),
        ),
      ),
      child: Column(
        children: [

          Row(
            children: [
              IconButton(
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const DashboardScreen(),
                    ),
                  );
                },
                icon: const Icon(
                  Icons
                      .arrow_back_ios_new_rounded,
                  color: Colors.white,
                ),
              ),

              const Expanded(
                child: Center(
                  child: Text(
                    "Orders Schedule",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight:
                          FontWeight.w900,
                      fontSize: 22,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 48),
            ],
          ),

          const SizedBox(height: 20),

          TabBar(
            indicatorColor: green,
            indicatorWeight: 4,
            dividerColor: Colors.transparent,
            labelColor: green,
            unselectedLabelColor: Colors.white60,
            tabs: const [
              Tab(text: "Pending"),
              Tab(text: "Confirmed"),
              Tab(text: "Pickup"),
            ],
          )
        ],
      ),
    );
  }

  // ORDERS LIST
  Widget _buildOrdersList({
    required BuildContext context,
    required String status,
    required String buttonText,
    required String nextStatus,
    required bool isDark,
    required Color textColor,
    required Color subtextColor,
  }) {
    final currentUser =
        FirebaseAuth.instance.currentUser;

    const green = Color(0xFF10B981);
    const navy = Color(0xFF0B132B);

    return StreamBuilder<QuerySnapshot>(
      stream: status == 'Pending'
          ? FirebaseFirestore.instance
              .collection('pickups')
              .where(
                'status',
                isEqualTo: status,
              )
              .snapshots()
          : FirebaseFirestore.instance
              .collection('pickups')
              .where(
                'status',
                isEqualTo: status,
              )
              .where(
                'agentId',
                isEqualTo:
                    currentUser!.uid,
              )
              .snapshots(),
      builder: (context, snapshot) {

        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child:
                CircularProgressIndicator(
              color: green,
            ),
          );
        }

        if (!snapshot.hasData ||
            snapshot.data!.docs.isEmpty) {
          return Center(
            child: Text(
              "No $status Orders",
              style: TextStyle(
                color: textColor,
                fontWeight:
                    FontWeight.bold,
                fontSize: 20,
              ),
            ),
          );
        }

       final orders = snapshot.data!.docs;

       orders.sort((a, b) {

         final dataA =
             a.data() as Map<String, dynamic>;

         final dataB =
             b.data() as Map<String, dynamic>;

         return _getPickupDateTime(dataA)
             .compareTo(
           _getPickupDateTime(dataB),
         );
       });

        return ListView.builder(
          padding:
              const EdgeInsets.all(16),
          itemCount: orders.length,
          itemBuilder:
              (context, index) {

            final order =
                orders[index];

            final data =
                order.data()
                    as Map<String, dynamic>;

            final address =
                data['addressDetails']
                    as Map<String,
                        dynamic>?;

            final pickupDateTime =
                _getPickupDateTime(
                    data);

            final difference =
                pickupDateTime
                    .difference(
                        DateTime.now());

            final canStartPickup =
                DateTime.now()
                    .isAfter(
              pickupDateTime,
            );

            final hours =
                difference.inHours;

            final minutes =
                difference.inMinutes %
                    60;

            Color timerColor =
                Colors.green;

            if (difference
                    .inMinutes <
                30) {
              timerColor =
                  Colors.orange;
            }

            if (difference
                    .inMinutes <
                10) {
              timerColor = Colors.red;
            }

            return Container(
              margin:
                  const EdgeInsets.only(
                bottom: 20,
              ),
              padding:
                  const EdgeInsets.all(
                      20),
              decoration:
                  BoxDecoration(
                color: isDark
                    ? const Color(
                        0xFF162032)
                    : Colors.white,
                borderRadius:
                    BorderRadius
                        .circular(
                            28),
                boxShadow: [
                  BoxShadow(
                    color: green
                        .withAlpha(
                            20),
                    blurRadius: 15,
                    offset:
                        const Offset(
                            0, 5),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment
                        .start,
                children: [

                  // CUSTOMER
                  Row(
                    children: [

                      Container(
                        padding:
                            const EdgeInsets
                                .all(10),
                        decoration:
                            BoxDecoration(
                          color: green
                              .withAlpha(
                                  20),
                          shape: BoxShape
                              .circle,
                        ),
                        child:
                            const Icon(
                          Icons.eco,
                          color: green,
                        ),
                      ),

                      const SizedBox(
                          width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [

                            Text(
                              data['customerName'] ??
                                  '',
                              style:
                                  TextStyle(
                                color:
                                    textColor,
                                fontSize:
                                    18,
                                fontWeight:
                                    FontWeight
                                        .w900,
                              ),
                            ),

                            const SizedBox(
                                height:
                                    5),

                            Text(
                              data['customerPhone'] ??
                                  '',
                              style:
                                  TextStyle(
                                color:
                                    subtextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(
                      height: 20),

                  // ADDRESS
                  Row(
                    children: [

                      const Icon(
                        Icons
                            .location_on_rounded,
                        color: green,
                      ),

                      const SizedBox(
                          width: 8),

                      Expanded(
                        child: Text(
                          address?[
                                  'fullAddress'] ??
                              '',
                          style:
                              TextStyle(
                            color:
                                subtextColor,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(
                      height: 11),

                  // DATE + TIME
                  Row(
                    children: [

                      Expanded(
                        child:
                            _miniBox(
                          isDark,
                          Icons
                              .calendar_month,
                          data['pickupDate']
                                  is Timestamp
                              ? DateFormat(
                                      'dd MMM yyyy')
                                  .format(
                                  (data['pickupDate']
                                          as Timestamp)
                                      .toDate(),
                                )
                              : '',
                        ),
                      ),

                      const SizedBox(
                          width: 8),

                      Expanded(
                        child:
                            _miniBox(
                          isDark,
                          Icons
                              .access_time_filled,
                          data['pickupTimeSlot'] ??
                              '',
                        ),
                      ),
                    ],
                  ),

                  // ACCEPTED TIME
                  if (status ==
                          'Confirmed' &&
                      data['acceptedAt'] !=
                          null)
                    Padding(
                      padding:
                          const EdgeInsets
                              .only(
                        top: 15,
                      ),
                      child: Row(
                        children: [

                          const Icon(
                            Icons
                                .check_circle,
                            color: Colors
                                .green,
                            size: 10,
                          ),

                          const SizedBox(
                              width: 6),

                          Text(
                            "Accepted at ${DateFormat('hh:mm a').format(
                              (data['acceptedAt']
                                      as Timestamp)
                                  .toDate(),
                            )}",
                            style:
                                TextStyle(
                              color:
                                  textColor,
                              fontWeight:
                                  FontWeight
                                      .bold,
                            ),
                          ),
                        ],
                      ),
                    ),

                  // TIMER
                  if (status ==
                      'Confirmed')
                    Container(
                      margin:
                          const EdgeInsets
                              .only(
                        top: 11,
                      ),
                      padding:
                          const EdgeInsets
                              .all(11),
                      decoration:
                          BoxDecoration(
                        color: timerColor
                            .withAlpha(
                                20),
                        borderRadius:
                            BorderRadius
                                .circular(
                                    11),
                      ),
                      child: Row(
                        children: [

                          Icon(
                            Icons.timer,
                            color:
                                timerColor,
                          ),

                          const SizedBox(
                              width: 10),

                          Expanded(
                            child: Text(
                              canStartPickup
                                  ? "Pickup Ready"
                                  : "Pickup in ${hours}h ${minutes}m",
                              style:
                                  TextStyle(
                                color:
                                    timerColor,
                                fontWeight:
                                    FontWeight
                                        .w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(
                      height: 20),

                  // BUTTONS
                  if (status ==
                      'Pending')
                    Row(
                      children: [

                        // DECLINE
                        Expanded(
                          child:
                              GestureDetector(
                            onTap:
                                () async {
                              await FirebaseFirestore
                                  .instance
                                  .collection(
                                      'pickups')
                                  .doc(
                                      order.id)
                                  .update({
                                'declinedBy':
                                    FieldValue
                                        .arrayUnion([
                                  currentUser!
                                      .uid
                                ]),
                              });

                              ScaffoldMessenger.of(
                                      context)
                                  .showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      "Order Declined"),
                                ),
                              );
                            },
                            child:
                                Container(
                              padding:
                                  const EdgeInsets
                                      .symmetric(
                                vertical:
                                    16,
                              ),
                              decoration:
                                  BoxDecoration(
                                color: Colors
                                    .red
                                    .withAlpha(
                                        20),
                                borderRadius:
                                    BorderRadius.circular(
                                        16),
                              ),
                              child:
                                  const Center(
                                child: Text(
                                  "Decline",
                                  style:
                                      TextStyle(
                                    color:
                                        Colors.red,
                                    fontWeight:
                                        FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(
                            width: 12),

                        // ACCEPT
                        Expanded(
                          child:
                              GestureDetector(
                            onTap:
                                () async {

                              await FirebaseFirestore
                                  .instance
                                  .collection(
                                      'pickups')
                                  .doc(
                                      order.id)
                                  .update({
                                'status':
                                    'Confirmed',
                                'agentId':
                                    currentUser!
                                        .uid,
                                'acceptedAt':
                                    FieldValue
                                        .serverTimestamp(),
                              });

                              ScaffoldMessenger.of(
                                      context)
                                  .showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      "Order Accepted"),
                                  backgroundColor:
                                      green,
                                ),
                              );

                              Future.delayed(
                                const Duration(
                                    milliseconds:
                                        300),
                                () {
                                  DefaultTabController.of(
                                          context)
                                      ?.animateTo(
                                          1);
                                },
                              );
                            },
                            child:
                                Container(
                              padding:
                                  const EdgeInsets
                                      .symmetric(
                                vertical:
                                    16,
                              ),
                              decoration:
                                  BoxDecoration(
                                gradient:
                                    const LinearGradient(
                                  colors: [
                                    green,
                                    Color(
                                        0xFF059669),
                                  ],
                                ),
                                borderRadius:
                                    BorderRadius.circular(
                                        16),
                              ),
                              child:
                                  const Center(
                                child: Text(
                                  "Accept",
                                  style:
                                      TextStyle(
                                    color:
                                        Colors.white,
                                    fontWeight:
                                        FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    )

                  else

                    // CONFIRMED + PICKUP BUTTON
                    GestureDetector(
                      onTap: status ==
                              'Confirmed'
                          ? (canStartPickup
                              ? () async {

                                  await FirebaseFirestore
                                      .instance
                                      .collection(
                                          'pickups')
                                      .doc(order
                                          .id)
                                      .update({

                                    'status':
                                        nextStatus,

                                    'pickupStarted':
                                        true,

                                    'pickupStartedAt':
                                        FieldValue
                                            .serverTimestamp(),
                                  });

                                  ScaffoldMessenger
                                          .of(
                                              context)
                                      .showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                          "Pickup Started"),
                                      backgroundColor:
                                          green,
                                    ),
                                  );

                                  Future.delayed(
                                    const Duration(
                                        milliseconds:
                                            300),
                                    () {
                                      DefaultTabController.of(
                                              context)
                                          ?.animateTo(
                                              2);
                                    },
                                  );
                                }
                              : null)
                          : () {

                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      OrderDetailsScreen(
                                    pickupAddress:
                                        address?[
                                                'fullAddress'] ??
                                            '',
                                    dropAddress:
                                        'Revive EcoTech',
                                    pickupDate:
                                        data['pickupDate']
                                                is Timestamp
                                            ? DateFormat(
                                                    'dd/MM/yyyy')
                                                .format(
                                                (data['pickupDate']
                                                        as Timestamp)
                                                    .toDate(),
                                              )
                                            : '',
                                    pickupTime:
                                        data['pickupTimeSlot'] ??
                                            '',
                                    customerPhone:
                                        data['customerPhone'] ??
                                            '',
                                    scrapItems:
                                        data['scrapItems'] ?? [],
                                    orderId:
                                        order.id,
                                    latitude:
                                        (address?[
                                                    'latitude'] ??
                                                0.0)
                                            .toDouble(),
                                    longitude:
                                        (address?[
                                                    'longitude'] ??
                                                0.0)
                                            .toDouble(),
                                    userId:
                                        data['userId'] ??
                                            '',
                                  ),
                                ),
                              );
                            },
                      child: Container(
                        padding:
                            const EdgeInsets
                                .symmetric(
                          vertical: 18,
                        ),
                        decoration:
                            BoxDecoration(
                          color: status ==
                                  'Confirmed'
                              ? (canStartPickup
                                  ? green
                                  : Colors.grey)
                              : navy,
                          borderRadius:
                              BorderRadius
                                  .circular(
                                      18),
                          boxShadow:
                              status ==
                                          'Confirmed' &&
                                      canStartPickup
                                  ? [
                                      BoxShadow(
                                        color: green
                                            .withAlpha(
                                                80),
                                        blurRadius:
                                            20,
                                        spreadRadius:
                                            2,
                                      ),
                                    ]
                                  : [],
                        ),
                        child: Row(
                          mainAxisAlignment:
                              MainAxisAlignment
                                  .center,
                          children: [

                            Text(
                              buttonText,
                              style:
                                  const TextStyle(
                                color:
                                    Colors.white,
                                fontWeight:
                                    FontWeight
                                        .w900,
                                fontSize: 16,
                              ),
                            ),

                            const SizedBox(
                                width: 8),

                            const Icon(
                              Icons
                                  .arrow_forward_ios_rounded,
                              color: Colors
                                  .white,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _miniBox(
    bool isDark,
    IconData icon,
    String text,
  ) {
    const green = Color(0xFF10B981);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF0B132B)
            : const Color(0xFFF0FAF6),
        borderRadius:
            BorderRadius.circular(12),
      ),
      child: Row(
        children: [

          Icon(
            icon,
            color: green,
            size: 14,
          ),

          const SizedBox(width: 6),

          Expanded(
            child: Text(
              text,
              overflow:
                  TextOverflow.ellipsis,
              style: TextStyle(
                color: isDark
                    ? Colors.white
                    : Colors.black87,
                fontWeight:
                    FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static DateTime _getPickupDateTime(
      Map<String, dynamic> data) {
    try {
      final pickupDate =
          data['pickupDate'];

      final pickupTime =
          data['pickupTimeSlot']
                  ?.toString() ??
              '';

      DateTime date;

      if (pickupDate is Timestamp) {
        date = pickupDate.toDate();
      } else {
        date = DateTime.now();
      }

      final cleanedTime =
          pickupTime
              .split('-')
              .first
              .trim();

      final isPM = cleanedTime
          .toLowerCase()
          .contains('pm');

      final time = cleanedTime
          .replaceAll(
              RegExp(r'[a-zA-Z]'),
              '')
          .trim();

      final parts = time.split(':');

      int hour =
          int.parse(parts[0]);

      int minute = parts.length > 1
          ? int.parse(parts[1])
          : 0;

      if (isPM && hour < 12) {
        hour += 12;
      }

      if (!isPM && hour == 12) {
        hour = 0;
      }

      return DateTime(
        date.year,
        date.month,
        date.day,
        hour,
        minute,
      );
    } catch (e) {
      return DateTime.now();
    }
  }
}