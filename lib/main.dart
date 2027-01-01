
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
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF173B67)),
        useMaterial3: true,
        splashFactory: InkSparkle.splashFactory,
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            elevation: 2,
            animationDuration: const Duration(milliseconds: 180),
            overlayColor: Colors.white24,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 2,
            animationDuration: const Duration(milliseconds: 180),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            animationDuration: const Duration(milliseconds: 180),
            overlayColor: const Color(0x22173B67),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            animationDuration: const Duration(milliseconds: 180),
            foregroundColor: const Color(0xFF173B67),
            overlayColor: const Color(0x22173B67),
          ),
        ),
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

  @override
  Widget build(BuildContext context) {
    final uid = auth.currentUser!.uid;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: db.collection('admins').doc(uid).snapshots(),
      builder: (context, adminSnapshot) {
        final isAuthorizedAdmin = adminSnapshot.data?.exists ?? false;
        final destinations = <NavigationDestination>[
          const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          const NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'My Bookings'),
          if (isAuthorizedAdmin)
            const NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Admin')
          else
            const NavigationDestination(icon: Icon(Icons.home_work_outlined), selectedIcon: Icon(Icons.home_work), label: 'Owner Bookings'),
          const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ];
        final pages = <Widget>[
          const CustomerDashboardScreen(),
          const MyBookingsScreen(),
          if (isAuthorizedAdmin) const AdminDashboardScreen() else const OwnerBookingsScreen(),
          const ProfileScreen(),
        ];
        if (tab >= pages.length) tab = 0;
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
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            child: KeyedSubtree(key: ValueKey(tab), child: pages[tab]),
          ),
          floatingActionButton: tab == 0
              ? FloatingActionButton.extended(
                  backgroundColor: const Color(0xFF176B55),
                  foregroundColor: Colors.white,
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AddListingScreen()),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text('Add Listing'),
                )
              : null,
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (value) => setState(() => tab = value),
            destinations: destinations,
          ),
        );
      },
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

      final userProfile = await db.collection('users').doc(user.uid).get();
      final renterName = (userProfile.data()?['name'] ??
              user.displayName ??
              user.email ??
              'Customer').toString();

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
        'renterName': renterName,
        'status': 'pending',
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
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFC0392B),
                          side: const BorderSide(color: Color(0xFFC0392B)),
                        ),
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
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF176B55),
                        foregroundColor: Colors.white,
                      ),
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
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF245B9A),
              foregroundColor: Colors.white,
            ),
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

  Future<void> updateBooking(BuildContext context, String status) async {
    try {
      await db.collection('bookings').doc(doc.id).update({
        'status': status == 'accepted' ? 'approved' : status,
        'decisionAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) {
        showMessage(context, status == 'rejected'
            ? 'Booking reject kar di gayi.'
            : 'Booking accept kar li gayi.');
      }
    } catch (e) {
      if (context.mounted) showMessage(context, errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = doc.data();
    final status = (data['status'] ?? 'pending').toString().toLowerCase();
    final statusColor = status == 'approved' || status == 'accepted'
        ? const Color(0xFF16834A)
        : status == 'rejected' ? const Color(0xFFC0392B) : const Color(0xFFB7791F);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text((data['title'] ?? 'Rental Booking').toString(),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Customer: ${data['renterName'] ?? data['renterEmail'] ?? 'Customer'}'),
            Text('Category: ${data['category'] ?? '-'}'),
            Text('Rent: ₹${data['rent'] ?? '-'} / ${data['unit'] ?? 'day'}'),
            if ((data['location'] ?? '').toString().isNotEmpty)
              Text('Location: ${data['location']}'),
            if (data['createdAt'] is Timestamp)
              Text('Booking date: ${(data['createdAt'] as Timestamp).toDate().toLocal().toString().split('.').first}'),
            const SizedBox(height: 8),
            Chip(
              avatar: Icon(Icons.circle, size: 11, color: statusColor),
              label: Text(status.toUpperCase()),
              backgroundColor: statusColor.withValues(alpha: 0.10),
            ),
            if ((data['description'] ?? '').toString().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Details: ${data['description']}'),
              ),
            if (admin || isOwner) ...[
              const SizedBox(height: 10),
              const Text('Booking Decision', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 9,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF16834A),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: status == 'pending' ? () => updateBooking(context, 'approved') : null,
                    icon: const Icon(Icons.check),
                    label: const Text('Accept Booking'),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFC0392B),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: status == 'pending' ? () => updateBooking(context, 'rejected') : null,
                    icon: const Icon(Icons.close),
                    label: const Text('Reject Booking'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------- ADMIN DASHBOARD ----------------
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = auth.currentUser!.uid;
    final listingsStream = db.collection('listings').where('ownerId', isEqualTo: uid).snapshots();
    final bookingsStream = db.collection('bookings').where('ownerId', isEqualTo: uid).snapshots();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: listingsStream,
      builder: (context, listingSnapshot) {
        if (listingSnapshot.hasError) {
          return Center(child: Text(errorMessage(listingSnapshot.error!)));
        }
        if (!listingSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final listings = listingSnapshot.data!.docs;
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: bookingsStream,
          builder: (context, bookingSnapshot) {
            if (bookingSnapshot.hasError) {
              return Center(child: Text(errorMessage(bookingSnapshot.error!)));
            }
            if (!bookingSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final bookings = bookingSnapshot.data!.docs.toList()
              ..sort((a, b) {
                final at = a.data()['createdAt'] as Timestamp?;
                final bt = b.data()['createdAt'] as Timestamp?;
                return (bt?.millisecondsSinceEpoch ?? 0).compareTo(at?.millisecondsSinceEpoch ?? 0);
              });
            final pending = bookings.where((d) => (d.data()['status'] ?? 'pending').toString().toLowerCase() == 'pending').length;
            final accepted = bookings.where((d) {
              final s = (d.data()['status'] ?? '').toString().toLowerCase();
              return s == 'approved' || s == 'accepted';
            }).length;
            final rejected = bookings.where((d) => (d.data()['status'] ?? '').toString().toLowerCase() == 'rejected').length;

            Widget metric(String title, int value, Color color, IconData icon) {
              return Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: color.withValues(alpha: 0.25)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(icon, color: color),
                  const SizedBox(height: 9),
                  Text('$value', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: color)),
                  Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                ]),
              );
            }

            return ListView(
              padding: const EdgeInsets.all(14),
              children: [
                const Text('Business Overview', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.55,
                  children: [
                    metric('Total Saman', listings.length, const Color(0xFF245B9A), Icons.inventory_2_outlined),
                    metric('Total Bookings', bookings.length, const Color(0xFF6546A5), Icons.calendar_month),
                    metric('Pending Bookings', pending, const Color(0xFFB7791F), Icons.hourglass_top),
                    metric('Accepted Bookings', accepted, const Color(0xFF16834A), Icons.check_circle_outline),
                    metric('Rejected Bookings', rejected, const Color(0xFFC0392B), Icons.cancel_outlined),
                  ],
                ),
                const SizedBox(height: 22),
                Row(children: [
                  const Expanded(child: Text('Recent Booking Requests', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold))),
                  TextButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OwnerBookingsScreen())),
                    child: const Text('Booking History'),
                  ),
                ]),
                const SizedBox(height: 8),
                if (bookings.isEmpty)
                  const Card(child: Padding(padding: EdgeInsets.all(18), child: Text('Abhi koi booking request nahi hai.')))
                else
                  ...bookings.take(5).map((doc) => BookingCard(doc: doc, admin: false, isOwner: true)),
                const SizedBox(height: 18),
                const Text('Mere Saman Aur Unki Bookings', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                if (listings.isEmpty)
                  const Card(child: Padding(padding: EdgeInsets.all(18), child: Text('Abhi aapne koi saman list nahi kiya hai.')))
                else
                  ...listings.map((listing) {
                    final data = listing.data();
                    final count = bookings.where((b) => b.data()['listingId'] == listing.id).length;
                    final photo = (data['imageUrl'] ?? '').toString();
                    return Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => showDialog<void>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text((data['title'] ?? 'Saman').toString()),
                            content: Text('Category: ${data['category'] ?? '-'}\nLocation: ${data['location'] ?? '-'}\nTotal bookings: $count\nRent: ₹${data['rent'] ?? '-'} / ${data['unit'] ?? 'day'}'),
                            actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
                          ),
                        ),
                        child: ListTile(
                          leading: photo.isEmpty
                              ? const CircleAvatar(child: Icon(Icons.inventory_2))
                              : CircleAvatar(backgroundImage: NetworkImage(photo)),
                          title: Text((data['title'] ?? 'Rental').toString()),
                          subtitle: Text('${data['category'] ?? '-'} • ${data['location'] ?? '-'}'),
                          trailing: Chip(label: Text('$count bookings')),
                        ),
                      ),
                    );
                  }),
              ],
            );
          },
        );
      },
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
