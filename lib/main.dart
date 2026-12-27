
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
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snapshot.hasData
            ? const HomeScreen()
            : const LoginScreen();
      },
    );
  }
}

// LOGIN AND REGISTRATION

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final name = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();

  bool isRegister = true;
  bool loading = false;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    address.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  void showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> submit() async {
    final mail = email.text.trim();
    final pass = password.text.trim();

    if (mail.isEmpty || pass.isEmpty) {
      showMessage('Email aur password bhariye.');
      return;
    }

    if (isRegister &&
        (name.text.trim().isEmpty ||
            phone.text.trim().isEmpty ||
            address.text.trim().isEmpty)) {
      showMessage('Sabhi details bhariye.');
      return;
    }

    if (isRegister && pass.length < 6) {
      showMessage('Password kam se kam 6 characters ka hona chahiye.');
      return;
    }

    setState(() => loading = true);

    try {
      if (isRegister) {
        final result = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(
          email: mail,
          password: pass,
        );

        final user = result.user!;

        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set({
          'uid': user.uid,
          'name': name.text.trim(),
          'phone': phone.text.trim(),
          'address': address.text.trim(),
          'email': mail,
          'role': 'customer',
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: mail,
          password: pass,
        );
      }
    } on FirebaseAuthException catch (e) {
      showMessage(e.message ?? e.code);
    } catch (e) {
      showMessage('Error: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget input(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool obscure = false,
    TextInputType keyboard = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboard,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                const Icon(Icons.home_work,
                    size: 75, color: Colors.green),
                const SizedBox(height: 12),
                const Text(
                  'GAV RENTAL',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text('Gaon ki Rental Service'),
                const SizedBox(height: 25),
                Text(
                  isRegister ? 'Naya Account Banaye' : 'Login Karein',
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 18),
                if (isRegister) ...[
                  input(name, 'Poora Naam', Icons.person),
                  input(phone, 'Mobile Number', Icons.phone,
                      keyboard: TextInputType.phone),
                  input(address, 'Gaon / Pata', Icons.location_on),
                ],
                input(email, 'Email Address', Icons.email,
                    keyboard: TextInputType.emailAddress),
                input(password, 'Password', Icons.lock, obscure: true),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: loading ? null : submit,
                    child: loading
                        ? const CircularProgressIndicator()
                        : Text(isRegister ? 'REGISTER' : 'LOGIN'),
                  ),
                ),
                TextButton(
                  onPressed: loading
                      ? null
                      : () => setState(() => isRegister = !isRegister),
                  child: Text(
                    isRegister
                        ? 'Pehle se account hai? Login karein'
                        : 'Naya account banayein',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// MAIN HOME

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const ListingsScreen(),
      const MyListingsScreen(),
      const BookingsScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gav Rental'),
        backgroundColor: Colors.green.shade100,
        actions: [
          IconButton(
            onPressed: () => FirebaseAuth.instance.signOut(),
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: pages[index],
      floatingActionButton: index == 1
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
              label: const Text('Samaan Jodein'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) {
          setState(() => index = value);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.search),
            label: 'Rental Dekhein',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2),
            label: 'Meri Listings',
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

// ALL RENTAL LISTINGS

class ListingsScreen extends StatelessWidget {
  const ListingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('listings')
          .where('status', isEqualTo: 'available')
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
          itemBuilder: (context, i) {
            return ListingCard(
              data: docs[i].data(),
              id: docs[i].id,
            );
          },
        );
      },
    );
  }
}

// OWNER LISTINGS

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
          return const Center(child: Text('Data load nahi hua.'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return const Center(
            child: Text('Aapne abhi koi item list nahi kiya hai.'),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(12),
          children: docs.map((doc) {
            return ListingCard(
              data: doc.data(),
              id: doc.id,
              showBooking: false,
            );
          }).toList(),
        );
      },
    );
  }
}

// LISTING CARD AND BOOKING REQUEST

class ListingCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final String id;
  final bool showBooking;

  const ListingCard({
    super.key,
    required this.data,
    required this.id,
    this.showBooking = true,
  });

  Future<void> book(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser!;
    final ownerId = data['ownerId'];

    if (ownerId == user.uid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Apna hi item book nahi kar sakte.'),
        ),
      );
      return;
    }

    try {
      await FirebaseFirestore.instance.collection('bookings').add({
        'listingId': id,
        'itemName': data['title'],
        'ownerId': ownerId,
        'customerId': user.uid,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking request bhej di gayi hai.'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Booking error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              (data['title'] ?? 'Rental Item').toString(),
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 7),
            Text('Category: ${data['category'] ?? '-'}'),
            Text('Location: ${data['location'] ?? '-'}'),
            Text('Rent: ₹${data['rent'] ?? '-'} / ${data['unit'] ?? 'day'}'),
            Text('Owner: ${data['ownerName'] ?? '-'}'),
            if (data['description'] != null)
              Text('Details: ${data['description']}'),
            if (showBooking) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => book(context),
                  icon: const Icon(Icons.calendar_month),
                  label: const Text('Booking Request'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ADD NEW RENTAL ITEM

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
    'Tools',
    'Vehicles',
    'Electronics',
    'Furniture',
    'House',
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
        const SnackBar(content: Text('Zaroori details bhariye.')),
      );
      return;
    }

    final amount = double.tryParse(rent.text.trim());

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sahi rent amount daliye.')),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final user = FirebaseAuth.instance.currentUser!;
      final profile = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      await FirebaseFirestore.instance.collection('listings').add({
        'title': title.text.trim(),
        'category': category,
        'location': location.text.trim(),
        'rent': amount,
        'unit': unit,
        'description': description.text.trim(),
        'ownerId': user.uid,
        'ownerName': profile.data()?['name'] ?? user.email ?? 'Owner',
        'status': 'available',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rental item publish ho gaya!')),
        );
        Navigator.pop(context);
      }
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

// BOOKING REQUESTS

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
          itemBuilder: (context, i) {
            final data = docs[i].data();

    
