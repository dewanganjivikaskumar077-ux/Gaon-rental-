
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const GavRentalApp());
}

final auth = FirebaseAuth.instance;
final db = FirebaseFirestore.instance;

class GavRentalApp extends StatelessWidget {
  const GavRentalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gaon Rental',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: auth.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.data == null) return const LoginScreen();
        return const HomeScreen();
      },
    );
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
    ),
  );
}

String errorMessage(Object error) {
  if (error is FirebaseAuthException) {
    return error.message ?? error.code;
  }
  if (error is FirebaseException) {
    return error.message ?? error.code;
  }
  return error.toString();
}

// ---------------- LOGIN / REGISTER ----------------

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  bool isRegister = false;
  bool loading = false;

  Future<void> submit() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      showMessage(context, 'Email aur password bharo');
      return;
    }

    if (isRegister && name.text.trim().isEmpty) {
      showMessage(context, 'Apna naam bharo');
      return;
    }

    setState(() => loading = true);

    try {
      if (isRegister) {
        final result = await auth.createUserWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text.trim(),
        );

        await db.collection('users').doc(result.user!.uid).set({
          'name': name.text.trim(),
          'email': email.text.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        await auth.signInWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text.trim(),
        );
      }
    } catch (e) {
      if (mounted) showMessage(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gaon Rental')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Icon(Icons.home_work, size: 75, color: Colors.green),
              const SizedBox(height: 15),
              Text(
                isRegister ? 'Create Account' : 'Welcome to Gaon Rental',
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 25),
              if (isRegister) ...[
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Your name'),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: password,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password'),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: loading ? null : submit,
                  child: loading
                      ? const CircularProgressIndicator()
                      : Text(isRegister ? 'Register' : 'Login'),
                ),
              ),
              TextButton(
                onPressed: loading
                    ? null
                    : () => setState(() => isRegister = !isRegister),
                child: Text(
                  isRegister
                      ? 'Already have an account? Login'
                      : 'New user? Create account',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------- HOME ----------------

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int tab = 0;

  Future<bool> isAdmin() async {
    final uid = auth.currentUser!.uid;
    final doc = await db.collection('admins').doc(uid).get();
    return doc.exists;
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
  const CustomerDashboardScreen(),
  const MyBookingsScreen(),
  const OwnerBookingsScreen(),
  const ProfileScreen(),
];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gaon Rental'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: () async => auth.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: pages[tab],
      floatingActionButton: tab == 0
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AddListingScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Listing'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (value) => setState(() => tab = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month),
            label: 'My Bookings',
          ),
                    NavigationDestination(
            icon: Icon(Icons.home_work),
            label: 'Owner Bookings',
          ),
          NavigationDestination(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

// ---------------- CUSTOMER DASHBOARD ----------------

class CustomerDashboardScreen extends StatefulWidget {
  const CustomerDashboardScreen({super.key});

  @override
  State<CustomerDashboardScreen> createState() =>
      _CustomerDashboardScreenState();
}

class _CustomerDashboardScreenState extends State<CustomerDashboardScreen> {
  final searchController = TextEditingController();
  String selectedCategory = 'All';
  String selectedSort = 'Newest';

  final categories = const [
    'All',
    'Room',
    'House',
    'Shop',
    'Vehicle',
    'Agriculture Equipment',
    'Land',
    'Other',
  ];

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.collection('listings').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(errorMessage(snapshot.error!)));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs.where((doc) {
          final data = doc.data();
          final query = searchController.text.trim().toLowerCase();
          final title = (data['title'] ?? '').toString().toLowerCase();
          final category = (data['category'] ?? '').toString();
          final location = (data['location'] ?? '').toString().toLowerCase();

          final matchesSearch = query.isEmpty ||
              title.contains(query) ||
              category.toLowerCase().contains(query) ||
              location.contains(query);

          final matchesCategory = selectedCategory == 'All' ||
              category == selectedCategory;

          return matchesSearch && matchesCategory;
        }).toList();

        docs.sort((a, b) {
          final aData = a.data();
          final bData = b.data();

          if (selectedSort == 'Low to High' ||
              selectedSort == 'High to Low') {
            final aRent = (aData['rent'] as num?)?.toDouble() ?? 0;
            final bRent = (bData['rent'] as num?)?.toDouble() ?? 0;

            return selectedSort == 'Low to High'
                ? aRent.compareTo(bRent)
                : bRent.compareTo(aRent);
          }

          final aTime = aData['createdAt'] as Timestamp?;
          final bTime = bData['createdAt'] as Timestamp?;

          return (bTime?.millisecondsSinceEpoch ?? 0)
              .compareTo(aTime?.millisecondsSinceEpoch ?? 0);
        });

        return ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
          children: [
            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 12),
              child: Text(
                'Namaste!',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            // SEARCH BAR
            TextField(
              controller: searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search by name, category or location',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.clear),
                      ),
              ),
            ),

            const SizedBox(height: 12),

            // FILTER AND SORT
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: selectedCategory,
                    decoration: const InputDecoration(
                      labelText: 'Category Filter',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: categories.map((item) {
                      return DropdownMenuItem(
                        value: item,
                        child: Text(
                          item,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => selectedCategory = value);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: selectedSort,
                    decoration: const InputDecoration(
                      labelText: 'Sort By',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Newest',
                        child: Text('Newest'),
                      ),
                      DropdownMenuItem(
                        value: 'Low to High',
                        child: Text('Low to High'),
                      ),
                      DropdownMenuItem(
                        value: 'High to Low',
                        child: Text('High to Low'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => selectedSort = value);
                      }
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 10),
              child: Text(
                'Available Rentals',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            if (docs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 35),
                child: Center(
                  child: Text('Koi matching rental listing nahi mili.'),
                ),
              )
            else
              ...docs.map(
                (doc) => ListingCard(
                  id: doc.id,
                  data: doc.data(),
                ),
              ),
          ],
        );
      },
    );
  }
}

// ---------------- LISTINGS ----------------

class ListingsScreen extends StatelessWidget {
  const ListingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.collection('listings').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(errorMessage(snapshot.error!)));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs.toList();

        docs.sort((a, b) {
          final at = a.data()['createdAt'] as Timestamp?;
          final bt = b.data()['createdAt'] as Timestamp?;
          return (bt?.millisecondsSinceEpoch ?? 0)
              .compareTo(at?.millisecondsSinceEpoch ?? 0);
        });

        if (docs.isEmpty) {
          return const Center(
            child: Text('Abhi koi rental listing available nahi hai.'),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data();

            return ListingCard(
              id: doc.id,
              data: data,
            );
          },
        );
      },
    );
  }
}

class ListingCard extends StatefulWidget {
  final String id;
  final Map<String, dynamic> data;

  const ListingCard({
    super.key,
    required this.id,
    required this.data,
  });

  @override
  State<ListingCard> createState() => _ListingCardState();
}

class _ListingCardState extends State<ListingCard> {
  bool bookingLoading = false;
  bool deleting = false;

  Future<void> bookListing() async {
    final user = auth.currentUser;
    if (user == null || bookingLoading) return;

    final ownerId = (widget.data['ownerId'] ?? '').toString().trim();
    if (ownerId.isEmpty) {
      showMessage(context, 'This listing is missing owner information.');
      return;
    }
    if (ownerId == user.uid) {
      showMessage(context, 'You cannot book your own listing.');
      return;
    }

    setState(() => bookingLoading = true);

    try {
      // Read only this customer's bookings, then prevent another active
      // request for the same listing.
      final myBookings = await db
          .collection('bookings')
          .where('renterId', isEqualTo: user.uid)
          .get();
      final alreadyBooked = myBookings.docs.any((booking) {
        final bookingData = booking.data();
        final status =
            (bookingData['status'] ?? 'pending').toString().toLowerCase();
        return bookingData['listingId'] == widget.id &&
            (status == 'pending' ||
                status == 'approved' ||
                status == 'accepted');
      });

      if (alreadyBooked) {
        if (mounted) {
          showMessage(
            context,
            'You already have an active booking request for this listing.',
          );
        }
        return;
      }

      await db.collection('bookings').add({
        'listingId': widget.id,
        'title': widget.data['title'] ?? '',
        'category': widget.data['category'] ?? '',
        'location': widget.data['location'] ?? '',
        'description': widget.data['description'] ?? '',
        'imageUrl': widget.data['imageUrl'] ?? '',
        'rent': widget.data['rent'] ?? 0,
        'unit': widget.data['unit'] ?? 'day',
        'ownerId': ownerId,
        'renterId': user.uid,
        'renterEmail': user.email ?? '',
        'status': 'pending',
        'paymentStatus': 'unpaid',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.check_circle, color: Colors.green, size: 42),
          title: const Text('Booking Request Sent'),
          content: const Text(
            'Your booking is saved. Current status: PENDING. '
            'You can track it in My Bookings.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) showMessage(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => bookingLoading = false);
    }
  }

  Future<void> deleteListing() async {
    final user = auth.currentUser;
    if (user == null || deleting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this listing?'),
        content: const Text(
          'This listing can be deleted only when it has no booking records.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => deleting = true);
    try {
      final ownerBookings = await db
          .collection('bookings')
          .where('ownerId', isEqualTo: user.uid)
          .get();

      final hasBookings = ownerBookings.docs.any(
        (booking) => booking.data()['listingId'] == widget.id,
      );

      if (hasBookings) {
        showMessage(
          context,
          'This listing has booking history. It cannot be deleted.',
        );
        return;
      }

      await db.collection('listings').doc(widget.id).delete();
      if (mounted) showMessage(context, 'Listing deleted successfully.');
    } catch (e) {
      if (mounted) showMessage(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final imageUrl = (data['imageUrl'] ?? '').toString();
    final isOwner = data['ownerId'] == auth.currentUser?.uid;

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imageUrl.isNotEmpty)
            Image.network(
              imageUrl,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox(
                height: 100,
                child: Center(child: Icon(Icons.broken_image)),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (data['title'] ?? 'Rental').toString(),
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text('Category: ${data['category'] ?? '-'}'),
                Text('Location: ${data['location'] ?? '-'}'),
                Text(
                  'Rent: ₹${data['rent'] ?? '-'} / ${data['unit'] ?? 'day'}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                if ((data['description'] ?? '').toString().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(data['description'].toString()),
                  ),
                const SizedBox(height: 10),
                if (isOwner)
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Your Listing',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: deleting ? null : deleteListing,
                        icon: deleting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.delete_outline),
                        label: const Text('Delete'),
                      ),
                    ],
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: bookingLoading ? null : bookListing,
                      child: bookingLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Book Now'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- ADD LISTING ----------------

class AddListingScreen extends StatefulWidget {
  const AddListingScreen({super.key});

  @override
  State<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends State<AddListingScreen> {
  final title = TextEditingController();
  final location = TextEditingController();
  final rent = TextEditingController();
  final description = TextEditingController();
  final imageUrl = TextEditingController();

  String category = 'Room';
  String unit = 'day';
  bool loading = false;

  final categories = const [
    'Room',
    'House',
    'Shop',
    'Vehicle',
    'Agriculture Equipment',
    'Land',
    'Other',
  ];

  Future<void> saveListing() async {
    if (title.text.trim().isEmpty ||
        location.text.trim().isEmpty ||
        rent.text.trim().isEmpty) {
      showMessage(context, 'Title, location aur rent zaroor bharo.');
      return;
    }

    final amount = double.tryParse(rent.text.trim());
    if (amount == null || amount <= 0) {
      showMessage(context, 'Sahi rent amount bharo.');
      return;
    }

    setState(() => loading = true);

    try {
      final user = auth.currentUser!;

      await db.collection('listings').add({
        'title': title.text.trim(),
        'category': category,
        'location': location.text.trim(),
        'rent': amount,
        'unit': unit,
        'description': description.text.trim(),
        'imageUrl': imageUrl.text.trim(),
        'ownerId': user.uid,
        'ownerEmail': user.email ?? '',
        'status': 'available',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      showMessage(context, 'Listing successfully add ho gayi.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showMessage(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    title.dispose();
    location.dispose();
    rent.dispose();
    description.dispose();
    imageUrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Rental Listing')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: title,
            decoration: const InputDecoration(labelText: 'Listing title'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: category,
            decoration: const InputDecoration(labelText: 'Category'),
            items: categories.map((item) {
              return DropdownMenuItem(value: item, child: Text(item));
            }).toList(),
            onChanged: (value) {
              if (value != null) setState(() => category = value);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: location,
            decoration: const InputDecoration(
              labelText: 'Village / Location',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: rent,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            decoration: const InputDecoration(labelText: 'Rent amount (₹)'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: unit,
            decoration: const InputDecoration(labelText: 'Rent unit'),
            items: const [
              DropdownMenuItem(value: 'day', child: Text('Per day')),
              DropdownMenuItem(value: 'week', child: Text('Per week')),
              DropdownMenuItem(value: 'month', child: Text('Per month')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => unit = value);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: description,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Description'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: imageUrl,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Photo URL (optional)',
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: loading ? null : saveListing,
            child: loading
                ? const CircularProgressIndicator()
                : const Text('Save Listing'),
          ),
        ],
      ),
    );
  }
}

// ---------------- BOOKINGS ----------------

class MyBookingsScreen extends StatelessWidget {
  const MyBookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = auth.currentUser!.uid;

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: db.collection('admins').doc(uid).snapshots(),
      builder: (context, adminSnapshot) {
        final admin = adminSnapshot.data?.exists ?? false;

        final query = admin
            ? db.collection('bookings')
            : db.collection('bookings').where('renterId', isEqualTo: uid);

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: query.snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text(errorMessage(snapshot.error!)));
            }

            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final docs = snapshot.data!.docs.toList();

            docs.sort((a, b) {
              final at = a.data()['createdAt'] as Timestamp?;
              final bt = b.data()['createdAt'] as Timestamp?;
              return (bt?.millisecondsSinceEpoch ?? 0)
                  .compareTo(at?.millisecondsSinceEpoch ?? 0);
            });

            if (docs.isEmpty) {
              return const Center(child: Text('Abhi koi booking nahi hai.'));
            }

            return ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: docs.length,
              itemBuilder: (context, index) {
                return BookingCard(
                  doc: docs[index],
                  admin: admin,
                );
              },
            );
          },
        );
      },
    );
  }
}

class BookingCard extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final bool admin;
  final bool isOwner;

  const BookingCard({
    super.key,
    required this.doc,
    required this.admin,
    this.isOwner = false,
  });

    Future<void> updateBooking(
    BuildContext context,
    String status,
  ) async {
    try {
      await db.collection('bookings').doc(doc.id).update({
        'status': status == 'accepted' ? 'approved' : status,
        'decisionAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        showMessage(context, 'Booking update ho gayi.');
      }
    } catch (e) {
      if (context.mounted) {
        showMessage(context, errorMessage(e));
      }
    }
    }

  
  Future<void> updatePayment(
    BuildContext context,
    String status,
  ) async {
    try {
      await db.collection('bookings').doc(doc.id).update({
        'paymentStatus': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        showMessage(context, 'Payment status update ho gaya.');
      }
    } catch (e) {
      if (context.mounted) {
        showMessage(context, errorMessage(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = doc.data();
    final status = (data['status'] ?? 'pending').toString().toLowerCase();
    final paymentStatus =
        (data['paymentStatus'] ?? 'unpaid').toString();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              (data['title'] ?? 'Rental Booking').toString(),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text('Category: ${data['category'] ?? '-'}'),
            Text(
              'Rent: ₹${data['rent'] ?? '-'} / ${data['unit'] ?? 'day'}',
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Chip(
                  avatar: const Icon(Icons.info_outline, size: 16),
                  label: Text(status.toUpperCase()),
                ),
                Chip(
                  avatar: const Icon(Icons.payments_outlined, size: 16),
                  label: Text('Payment: $paymentStatus'),
                ),
              ],
            ),
            if ((data['location'] ?? '').toString().isNotEmpty)
              Text('Location: ${data['location']}'),
            if ((data['description'] ?? '').toString().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Details: ${data['description']}'),
              ),
            if (isOwner && (data['renterEmail'] ?? '').toString().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Booked by: ${data['renterEmail']}'),
              ),
            const SizedBox(height: 12),
            
            if (admin || isOwner) ...[
              const Text(
                'Booking Decision',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: status == 'pending'
                        ? () => updateBooking(context, 'accepted')
                        : null,
                    icon: const Icon(Icons.check),
                    label: const Text('Accept'),
                  ),
                  OutlinedButton.icon(
                    onPressed: status == 'pending'
                        ? () => updateBooking(context, 'rejected')
                        : null,
                    icon: const Icon(Icons.close),
                    label: const Text('Reject'),
                  ),
                    
                ],
              ),
              if (admin) ...[
                const SizedBox(height: 12),
                const Text(
                  'Payment Management',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    FilledButton.tonal(
                      onPressed: paymentStatus == 'paid'
                          ? null
                          : () => updatePayment(context, 'paid'),
                      child: const Text('Mark Paid'),
                    ),
                    OutlinedButton(
                      onPressed: paymentStatus == 'unpaid'
                          ? null
                          : () => updatePayment(context, 'unpaid'),
                      child: const Text('Mark Unpaid'),
                    ),
                  ],
                ),
              ],
            ],
          ],
         ),
      ),
    );
  }
}
// ---------------- OWNER BOOKINGS ----------------

class OwnerBookingsScreen extends StatelessWidget {
  const OwnerBookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = auth.currentUser!.uid;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db
          .collection('bookings')
          .where('ownerId', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(errorMessage(snapshot.error!)));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.inbox_outlined, size: 54),
                  SizedBox(height: 12),
                  Text(
                    'No booking requests yet',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Customer booking karega to request yahan dikhegi.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            return BookingCard(
  doc: docs[index],
  admin: false,
  isOwner: true,
);
          },
        );
      },
    );
  }
}
// ---------------- PROFILE ----------------

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = auth.currentUser;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.account_circle, size: 80),
            const SizedBox(height: 16),
            Text(
              user?.displayName ?? 'User',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(user?.email ?? 'Email available nahi hai'),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () async {
                await auth.signOut();
              },
              icon: const Icon(Icons.logout),
              label: const Text('Logout'),
            ),
          ],
        ),
      ),
    );
  }
}
