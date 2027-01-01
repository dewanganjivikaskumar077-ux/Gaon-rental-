
import 'dart:async';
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
    SnackBar(content: Text(message)),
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

              const SizedBox(height: 10),

              OutlinedButton.icon(
                icon: const Icon(Icons.phone_android),
                label: const Text('Login with Phone Number'),
                onPressed: loading
                    ? null
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PhoneAuthScreen(),
                          ),
                        );
                      },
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
        
if (adminSnapshot.hasError) {
  final currentUser = auth.currentUser;
  final projectId = Firebase.app().options.projectId;
  final uid = currentUser?.uid ?? 'NO_UID';

  return Scaffold(
    appBar: AppBar(
      title: const Text('Firebase Diagnostic'),
    ),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: SelectableText(
        'FIRESTORE ERROR:\n'
        '${adminSnapshot.error}\n\n'
        'PROJECT ID:\n'
        '$projectId\n\n'
        'LOGIN UID:\n'
        '$uid\n\n'
        'DOCUMENT PATH:\n'
        'admins/$uid',
        style: const TextStyle(fontSize: 16),
      ),
    ),
  );
}
        

if (adminSnapshot.connectionState == ConnectionState.waiting) {
  return const Scaffold(
    body: Center(child: CircularProgressIndicator()),
  );
}

if (!adminSnapshot.hasData) {
  return const Scaffold(
    body: Center(child: Text('Admin data not available')),
  );
}
        final admin = adminSnapshot.data!.exists;

        final pages = <Widget>[
          const ListingsScreen(),
          const MyBookingsScreen(),
          if (admin) const AdminDashboardScreen(),
          const ProfileScreen(),
        ];

        final destinations = <NavigationDestination>[
          const NavigationDestination(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Icons.calendar_month),
            label: 'My Bookings',
          ),
          if (admin)
            const NavigationDestination(
              icon: Icon(Icons.dashboard),
              label: 'Admin Dashboard',
            ),
          const NavigationDestination(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ];

        if (tab >= pages.length) {
          tab = 0;
        }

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
            onDestinationSelected: (value) {
              setState(() => tab = value);
            },
            destinations: destinations,
          ),
        );
      },
    );
  }
}


// ---------------- LISTINGS ----------------


class ListingsScreen extends StatefulWidget {
  const ListingsScreen({super.key});

  @override
  State<ListingsScreen> createState() => _ListingsScreenState();
}

class _ListingsScreenState extends State<ListingsScreen> {
  String searchQuery = '';
  String selectedCategory = 'All';
  String sortBy = 'Newest';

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

          final query = searchQuery.trim().toLowerCase();
          final title = (data['title'] ?? '').toString().toLowerCase();
          final category = (data['category'] ?? '').toString();
          final location = (data['location'] ?? '').toString().toLowerCase();
          final description =
              (data['description'] ?? '').toString().toLowerCase();

          final matchesSearch = query.isEmpty ||
              title.contains(query) ||
              category.toLowerCase().contains(query) ||
              location.contains(query) ||
              description.contains(query);

          final matchesCategory = selectedCategory == 'All' ||
              category == selectedCategory;

          return matchesSearch && matchesCategory;
        }).toList();

        docs.sort((a, b) {
          if (sortBy == 'Rent: Low to High') {
            final rentA = num.tryParse(
                  (a.data()['rent'] ?? 0).toString(),
                ) ??
                0;
            final rentB = num.tryParse(
                  (b.data()['rent'] ?? 0).toString(),
                ) ??
                0;
            return rentA.compareTo(rentB);
          }

          if (sortBy == 'Rent: High to Low') {
            final rentA = num.tryParse(
                  (a.data()['rent'] ?? 0).toString(),
                ) ??
                0;
            final rentB = num.tryParse(
                  (b.data()['rent'] ?? 0).toString(),
                ) ??
                0;
            return rentB.compareTo(rentA);
          }

          final at = a.data()['createdAt'] as Timestamp?;
          final bt = b.data()['createdAt'] as Timestamp?;
          return (bt?.millisecondsSinceEpoch ?? 0)
              .compareTo(at?.millisecondsSinceEpoch ?? 0);
        });

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
              child: TextField(
                onChanged: (value) {
                  setState(() => searchQuery = value);
                },
                decoration: InputDecoration(
                  hintText: 'Search by name, category or location',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            setState(() => searchQuery = '');
                          },
                        )
                      : null,
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: selectedCategory,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Category Filter',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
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
                      initialValue: sortBy,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Sort By',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Newest',
                          child: Text('Newest'),
                        ),
                        DropdownMenuItem(
                          value: 'Rent: Low to High',
                          child: Text('Low to High'),
                        ),
                        DropdownMenuItem(
                          value: 'Rent: High to Low',
                          child: Text('High to Low'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => sortBy = value);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: docs.isEmpty
                  ? const Center(
                      child: Text('Koi matching listing nahi mili.'),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 90),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final doc = docs[index];

                        return ListingCard(
                          id: doc.id,
                          data: doc.data(),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}


class ListingCard extends StatelessWidget {
  final String id;
  final Map<String, dynamic> data;

  const ListingCard({
    super.key,
    required this.id,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl = (data['imageUrl'] ?? '').toString();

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
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      final user = auth.currentUser;
                      if (user == null) return;

                      if (data['ownerId'] == user.uid) {
                        showMessage(context, 'Apni listing book nahi kar sakte.');
                        return;
                      }

                      try {
                        await db.collection('bookings').add({
                          'listingId': id,
                          'title': data['title'] ?? '',
                          'category': data['category'] ?? '',
                          'rent': data['rent'] ?? 0,
                          'unit': data['unit'] ?? 'day',
                          'ownerId': data['ownerId'],
                          'renterId': user.uid,
                          'renterEmail': user.email ?? '',
                          'status': 'pending',
                          'paymentStatus': 'unpaid',
                          'createdAt': FieldValue.serverTimestamp(),
                        });

                        if (context.mounted) {
                          showMessage(context, 'Booking request bhej di gayi.');
                        }
                      } catch (e) {
                        if (context.mounted) {
                          showMessage(context, errorMessage(e));
                        }
                      }
                    },
                    child: const Text('Book Now'),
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

  const BookingCard({
    super.key,
    required this.doc,
    required this.admin,
  });

  Future<void> updateBooking(
    BuildContext context,
    String status,
  ) async {
    try {
      await db.collection('bookings').doc(doc.id).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) showMessage(context, 'Booking update ho gayi.');
    } catch (e) {
      if (context.mounted) showMessage(context, errorMessage(e));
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
    final status = (data['status'] ?? 'pending').toString();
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
            Text('Booking Status: $status'),
            Text('Payment Status: $paymentStatus'),
            const SizedBox(height: 12),
            if (admin) ...[
              const Text(
                'Booking Decision',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: status == 'accepted'
                        ? null
                        : () => updateBooking(context, 'accepted'),
                    child: const Text('Accept'),
                  ),
                  OutlinedButton(
                    onPressed: status == 'rejected'
                        ? null
                        : () => updateBooking(context, 'rejected'),
                    child: const Text('Reject'),
                  ),
                ],
              ),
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

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db
          .collection('listings')
          .where('ownerId', isEqualTo: uid)
          .snapshots(),
      builder: (context, listingSnapshot) {
        if (listingSnapshot.hasError) {
          return Center(child: Text(errorMessage(listingSnapshot.error!)));
        }

        if (!listingSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final listings = listingSnapshot.data!.docs;

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db
              .collection('bookings')
              .where('ownerId', isEqualTo: uid)
              .snapshots(),
          builder: (context, bookingSnapshot) {
            if (bookingSnapshot.hasError) {
              return Center(
                child: Text(errorMessage(bookingSnapshot.error!)),
              );
            }

            if (!bookingSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final bookings = bookingSnapshot.data!.docs;
            final pending = bookings
                .where((doc) => doc.data()['status'] == 'pending')
                .length;

            return ListView(
              padding: const EdgeInsets.all(14),
              children: [
                const Text(
                  'Admin Dashboard',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),

                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.6,
                  children: [
                    _AdminStatCard(
                      title: 'Total Listings',
                      value: '${listings.length}',
                      icon: Icons.inventory_2,
                    ),
                    _AdminStatCard(
                      title: 'Total Bookings',
                      value: '${bookings.length}',
                      icon: Icons.calendar_month,
                    ),
                    _AdminStatCard(
                      title: 'Pending Bookings',
                      value: '$pending',
                      icon: Icons.pending_actions,
                    ),
                  ],
                ),

                const SizedBox(height: 22),
                const Text(
                  'Mere Saman Aur Unki Bookings',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),

                if (listings.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('Aapki koi listing nahi hai.'),
                    ),
                  ),

                ...listings.map((listing) {
                  final data = listing.data();
                  final listingBookings = bookings
                      .where((booking) =>
                          booking.data()['listingId'] == listing.id)
                      .length;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.inventory_2),
                      ),
                      title: Text(
                        (data['title'] ?? 'Rental').toString(),
                      ),
                      subtitle: Text(
                        'Location: ${data['location'] ?? '-'}\n'
                        'Rent: ₹${data['rent'] ?? '-'} / '
                        '${data['unit'] ?? 'day'}\n'
                        'Bookings: $listingBookings',
                      ),
                      isThreeLine: true,
                      trailing: const Icon(Icons.arrow_forward_ios),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AdminListingBookingsScreen(
                              listingId: listing.id,
                              listingTitle:
                                  (data['title'] ?? 'Rental').toString(),
                            ),
                          ),
                        );
                      },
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

class _AdminStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _AdminStatCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 25),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              title,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class AdminListingBookingsScreen extends StatelessWidget {
  final String listingId;
  final String listingTitle;

  const AdminListingBookingsScreen({
    super.key,
    required this.listingId,
    required this.listingTitle,
  });

  @override
  Widget build(BuildContext context) {
    final uid = auth.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(title: Text(listingTitle)),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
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

          final docs = snapshot.data!.docs
              .where((doc) => doc.data()['listingId'] == listingId)
              .toList();

          if (docs.isEmpty) {
            return const Center(
              child: Text('Is listing ki abhi koi booking nahi hai.'),
            );
          }

          docs.sort((a, b) {
            final at = a.data()['createdAt'] as Timestamp?;
            final bt = b.data()['createdAt'] as Timestamp?;
            return (bt?.millisecondsSinceEpoch ?? 0)
                .compareTo(at?.millisecondsSinceEpoch ?? 0);
          });

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              return BookingCard(
                doc: docs[index],
                admin: true,
              );
            },
          );
        },
      ),
    );
  }
}

// ---------------- PROFILE SCREEN ----------------

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = auth.currentUser;

    if (user == null) {
      return const Center(child: Text('User login nahi hai.'));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const CircleAvatar(
          radius: 40,
          child: Icon(Icons.person, size: 45),
        ),
        const SizedBox(height: 20),
        Text('Email: ${user.email ?? "Phone account"}'),
        const SizedBox(height: 10),
        Text('Phone: ${user.phoneNumber ?? "Not linked"}'),
        const SizedBox(height: 20),
        FilledButton.icon(
          icon: const Icon(Icons.phone_android),
          label: Text(
            user.phoneNumber == null
                ? 'Link Phone Number'
                : 'Phone Number Verified',
          ),
          onPressed: user.phoneNumber != null
              ? null
              : () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PhoneAuthScreen(),
                    ),
                  );
                },
        ),
      ],
    );
  }
}

// ---------------- PHONE OTP AUTH ----------------

class PhoneAuthScreen extends StatefulWidget {
  const PhoneAuthScreen({super.key});

  @override
  State<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends State<PhoneAuthScreen> {
  final phoneController = TextEditingController();
  final otpController = TextEditingController();

  String? verificationId;
  int? resendToken;
  int resendSeconds = 0;
  Timer? resendTimer;
  bool sending = false;
  bool verifying = false;
  bool codeSent = false;
  bool finished = false;

  late final bool linkingExistingAccount;

  @override
  void initState() {
    super.initState();
    linkingExistingAccount = auth.currentUser != null;
  }
  
    void startResendCountdown() {
    resendTimer?.cancel();

    setState(() {
      resendSeconds = 60;
    });

    resendTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        if (resendSeconds <= 1) {
          timer.cancel();
          setState(() {
            resendSeconds = 0;
          });
        } else {
          setState(() {
            resendSeconds--;
          });
        }
      },
    );
    }
  
  Future<void> sendOtp({bool isResend = false}) async {
    final phone = phoneController.text.trim();
    if (isResend && resendSeconds > 0) return;

    if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone)) {
      showMessage(
        context,
        'Country code ke saath number likho. Example: +919876543210',
      );
      return;
    }

    setState(() => sending = true);

    try {
      await auth.verifyPhoneNumber(
        phoneNumber: phone,
        forceResendingToken: isResend ? resendToken : null,
        verificationCompleted: (credential) {
          _completeAuthentication(credential);
        },
        verificationFailed: (error) {
          if (mounted) {
            showMessage(context, errorMessage(error));
          }
        },
                codeSent: (id, token) {
          if (!mounted) return;

          setState(() {
            verificationId = id;
            resendToken = token;
            codeSent = true;
          });

          startResendCountdown();

          showMessage(context, 'OTP bhej diya gaya hai.');
        },
        codeAutoRetrievalTimeout: (id) {
          verificationId = id;
        },
      );
    } catch (e) {
      if (mounted) {
        showMessage(context, errorMessage(e));
      }
    } finally {
      if (mounted) {
        setState(() => sending = false);
      }
    }
  }

  Future<void> verifyOtp() async {
    final id = verificationId;
    final otp = otpController.text.trim();

    if (id == null) {
      showMessage(context, 'Pehle OTP bhejo.');
      return;
    }

    if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
      showMessage(context, '6 digit OTP bharo.');
      return;
    }

    final credential = PhoneAuthProvider.credential(
      verificationId: id,
      smsCode: otp,
    );

    await _completeAuthentication(credential);
  }

  Future<void> _completeAuthentication(
    PhoneAuthCredential credential,
  ) async {
    if (finished || !mounted) return;

    finished = true;
    setState(() => verifying = true);

    try {
      UserCredential result;

      if (linkingExistingAccount) {
        final user = auth.currentUser;

        if (user == null) {
          throw Exception('Login session nahi mila. Dobara login karo.');
        }

        result = await user.linkWithCredential(credential);
      } else {
        result = await auth.signInWithCredential(credential);
      }

      final user = result.user;

      if (user == null) {
        throw Exception('Authentication complete nahi hua.');
      }

      await db.collection('users').doc(user.uid).set({
        'phoneNumber': user.phoneNumber,
        'phoneVerifiedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;

      showMessage(
        context,
        linkingExistingAccount
            ? 'Phone number account se link ho gaya.'
            : 'Phone number se login successful.',
      );

      if (linkingExistingAccount) {
        Navigator.pop(context);
      } else {
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    } catch (e) {
      finished = false;

      if (mounted) {
        showMessage(context, errorMessage(e));
      }
    } finally {
      if (mounted) {
        setState(() => verifying = false);
      }
    }
  }

  @override
  void dispose() {
    resendTimer?.cancel();
    phoneController.dispose();
    otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Phone Number Verification'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            enabled: !codeSent && !sending,
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              hintText: '+919876543210',
            ),
          ),
          const SizedBox(height: 15),
          FilledButton(
            onPressed: sending || codeSent
                ? null
                : sendOtp,
            child: sending
                ? const CircularProgressIndicator()
                : const Text('Send OTP'),
          ),
          if (codeSent) ...[
            const SizedBox(height: 20),
            TextField(
              controller: otpController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: 'Enter 6 Digit OTP',
              ),
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: verifying ? null : verifyOtp,
              child: verifying
                  ? const CircularProgressIndicator()
                  : const Text('Verify OTP'),
            ),
                        const SizedBox(height: 10),
            TextButton(
              onPressed: sending || resendSeconds > 0
                  ? null
                  : () => sendOtp(isResend: true),
              child: Text(
                resendSeconds > 0
                    ? 'Resend OTP in $resendSeconds seconds'
                    : 'Resend OTP',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
