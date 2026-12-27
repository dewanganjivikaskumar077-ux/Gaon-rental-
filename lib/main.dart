
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const GavRentalApp());
}

class GavRentalApp extends StatelessWidget {
  const GavRentalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gav Rental',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
        ),
      ),
      home: const AuthGate(),
    );
  }
}

// AUTH GATE

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.data != null) {
          return const HomeScreen();
        }
        return const LoginScreen();
      },
    );
  }
}

// LOGIN AND REGISTER

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  bool registerMode = false;
  bool loading = false;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (email.text.trim().isEmpty || password.text.length < 6) {
      message('Email bharo aur password kam se kam 6 characters ka rakho.');
      return;
    }

    if (registerMode && name.text.trim().isEmpty) {
      message('Apna naam bharo.');
      return;
    }

    setState(() => loading = true);

    try {
      if (registerMode) {
        final result = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text.trim(),
        );

        await FirebaseFirestore.instance
            .collection('users')
            .doc(result.user!.uid)
            .set({
          'name': name.text.trim(),
          'email': email.text.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text.trim(),
        );
      }
    } on FirebaseAuthException catch (e) {
      message(e.message ?? 'Login/Register nahi ho paya.');
    } catch (e) {
      message('Error: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Icon(Icons.home_work, size: 75, color: Colors.green),
              const SizedBox(height: 12),
              const Text(
                'GAV RENTAL',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const Text('Gaon mein rental saman ki suvidha'),
              const SizedBox(height: 30),
              if (registerMode)
                TextField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Aapka naam',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
              if (registerMode) const SizedBox(height: 14),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: password,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: loading ? null : submit,
                  child: loading
                      ? const CircularProgressIndicator()
                      : Text(registerMode ? 'REGISTER' : 'LOGIN'),
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() => registerMode = !registerMode);
                },
                child: Text(
                  registerMode
                      ? 'Pehle se account hai? Login'
                      : 'Naya account banayein',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// HOME SCREEN

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  final pages = const [
    RentalScreen(),
    MyListingsScreen(),
    BookingsScreen(),
    ProfileScreen(),
  ];

  final titles = const [
    'Gav Rental',
    'Meri Listings',
    'Meri Bookings',
    'Profile',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[selectedIndex]),
      ),
      body: pages[selectedIndex],
      floatingActionButton: selectedIndex == 0 || selectedIndex == 1
          ? FloatingActionButton(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AddListingScreen(),
                  ),
                );
              },
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.search),
            label: 'Rental',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2),
            label: 'My Items',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month),
            label: 'Bookings',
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

// RENTAL LISTINGS

class RentalScreen extends StatelessWidget {
  const RentalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('listings')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Listings load nahi hui.'));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return const Center(
            child: Text('Abhi koi rental item available nahi hai.'),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data();
            final ownerId = data['ownerId'] ?? '';

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['title'] ?? 'Rental Item',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('Category: ${data['category'] ?? '-'}'),
                    Text('Location: ${data['location'] ?? '-'}'),
                    Text(
                      'Rent: ₹${data['rent'] ?? '-'} / ${data['unit'] ?? 'day'}',
                    ),
                    Text('Details: ${data['description'] ?? '-'}'),
                    const SizedBox(height: 10),
                    if (ownerId != FirebaseAuth.instance.currentUser?.uid)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          icon: const Icon(Icons.calendar_month),
                          label: const Text('BOOK NOW'),
                          onPressed: () async {
                            try {
                              await FirebaseFirestore.instance
                                  .collection('bookings')
                                  .add({
                                'listingId': docs[index].id,
                                'itemTitle': data['title'] ?? '',
                                'ownerId': ownerId,
                                'customerId':
                                    FirebaseAuth.instance.currentUser!.uid,
                                'status': 'Pending',
                                'createdAt':
                                    FieldValue.serverTimestamp(),
                              });

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Booking request bhej di gayi!'),
                                ),
                              );
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Booking error: $e')),
                              );
                            }
                          },
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// MY LISTINGS

class MyListingsScreen extends StatelessWidget {
  const MyListingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('listings')
          .where('ownerId', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Items load nahi hue.'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return const Center(
            child: Text('Aapne abhi koi item publish nahi kiya.'),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data();

            return Card(
              child: ListTile(
                title: Text(data['title'] ?? 'Rental Item'),
                subtitle: Text(
                  '₹${data['rent'] ?? '-'} / ${data['unit'] ?? 'day'}'
                  '\n${data['location'] ?? ''}',
                ),
                isThreeLine: true,
                trailing: const Icon(Icons.check_circle, color: Colors.green),
              ),
            );
          },
        );
      },
    );
  }
}

// ADD NEW LISTING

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

  String category = 'Agriculture';
  String unit = 'day';
  bool loading = false;

  final categories = const [
    'Agriculture',
    'Vehicle',
    'Tools',
    'Construction',
    'Home Appliances',
    'Other',
  ];

  @override
  void dispose() {
    title.dispose();
    location.dispose();
    rent.dispose();
    description.dispose();
    super.dispose();
  }

  Future<void> saveListing() async {
    if (title.text.trim().isEmpty ||
        location.text.trim().isEmpty ||
        rent.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Zaroori details bharo.')),
      );
      return;
    }

    final amount = double.tryParse(rent.text.trim());

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sahi rent amount bharo.')),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final user = FirebaseAuth.instance.currentUser!;

      await FirebaseFirestore.instance.collection('listings').add({
        'title': title.text.trim(),
        'category': category,
        'location': location.text.trim(),
        'rent': amount,
        'unit': unit,
        'description': description.text.trim(),
        'ownerId': user.uid,
        'ownerEmail': user.email ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rental item publish ho gaya!')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Naya Rental Item')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          TextField(
            controller: title,
            decoration: const InputDecoration(
              labelText: 'Item ka naam',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            value: category,
            decoration: const InputDecoration(
              labelText: 'Category',
              border: OutlineInputBorder(),
            ),
            items: categories.map((item) {
              return DropdownMenuItem(
                value: item,
                child: Text(item),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) setState(() => category = value);
            },
          ),
          const SizedBox(height: 14),
          TextField(
            controller: location,
            decoration: const InputDecoration(
              labelText: 'Gaon / Location',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: rent,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Rent amount (₹)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            value: unit,
            decoration: const InputDecoration(
              labelText: 'Rent kis hisaab se?',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'hour', child: Text('Per Hour')),
              DropdownMenuItem(value: 'day', child: Text('Per Day')),
              DropdownMenuItem(value: 'week', child: Text('Per Week')),
              DropdownMenuItem(value: 'month', child: Text('Per Month')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => unit = value);
            },
          ),
          const SizedBox(height: 14),
          TextField(
            controller: description,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Item ki details',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: loading ? null : saveListing,
              child: loading
                  ? const CircularProgressIndicator()
                  : const Text('PUBLISH LISTING'),
            ),
          ),
        ],
      ),
    );
  }
}

// BOOKINGS

class BookingsScreen extends StatelessWidget {
  const BookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('customerId', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Bookings load nahi hui.'));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return const Center(
            child: Text('Aapki koi booking request nahi hai.'),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data();

            return Card(
              child: ListTile(
                leading: const Icon(Icons.event_note, color: Colors.green),
                title: Text(data['itemTitle'] ?? 'Rental Item'),
                subtitle: Text('Status: ${data['status'] ?? 'Pending'}'),
              ),
            );
          },
        );
      },
    );
  }
}

// PROFILE

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFiresto
