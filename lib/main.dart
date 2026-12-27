
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

final FirebaseFirestore db = FirebaseFirestore.instance;
final FirebaseAuth auth = FirebaseAuth.instance;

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
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

// AUTH GATE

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

        if (snapshot.hasData) {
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
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool registerMode = false;
  bool loading = false;
  bool hidePassword = true;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();
    final name = nameController.text.trim();

    if (email.isEmpty || password.length < 6) {
      showMessage(
        context,
        'Email bharo aur password kam se kam 6 characters ka rakho.',
      );
      return;
    }

    if (registerMode && name.isEmpty) {
      showMessage(context, 'Apna naam bharo.');
      return;
    }

    setState(() => loading = true);

    try {
      if (registerMode) {
        final result = await auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        await db.collection('users').doc(result.user!.uid).set({
          'name': name,
          'email': email,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        await auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        showMessage(context, e.message ?? 'Authentication failed.');
      }
    } catch (e) {
      if (mounted) showMessage(context, 'Error: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 450),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.home_work,
                    size: 75,
                    color: Colors.green,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Gav Rental',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    registerMode
                        ? 'Naya account banayein'
                        : 'Apne account mein login karein',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  if (registerMode) ...[
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Aapka naam',
                        prefixIcon: Icon(Icons.person),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email address',
                      prefixIcon: Icon(Icons.email),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: passwordController,
                    obscureText: hidePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() => hidePassword = !hidePassword);
                        },
                        icon: Icon(
                          hidePassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: loading ? null : submit,
                    child: Padding(
                      padding: const EdgeInsets.all(13),
                      child: loading
                          ? const CircularProgressIndicator()
                          : Text(registerMode ? 'Register' : 'Login'),
                    ),
                  ),
                  TextButton(
                    onPressed: loading
                        ? null
                        : () {
                            setState(() => registerMode = !registerMode);
                          },
                    child: Text(
                      registerMode
                          ? 'Pehle se account hai? Login karein'
                          : 'Naya account banayein',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// HOME

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  final List<Widget> pages = const [
    RentalScreen(),
    MyListingsScreen(),
    BookingsScreen(),
    ProfileScreen(),
  ];

  final List<String> titles = const [
    'Gav Rental',
    'Meri Listings',
    'Bookings',
    'Profile',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[selectedIndex]),
      ),
      body: IndexedStack(
        index: selectedIndex,
        children: pages,
      ),
      floatingActionButton: selectedIndex == 0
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
              label: const Text('Rental Add Karein'),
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
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2),
            label: 'My Listings',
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

class RentalScreen extends StatefulWidget {
  const RentalScreen({super.key});

  @override
  State<RentalScreen> createState() => _RentalScreenState();
}

class _RentalScreenState extends State<RentalScreen> {
  final searchController = TextEditingController();
  String selectedCategory = 'All';

  final List<String> categories = const [
    'All',
    'Agriculture',
    'Vehicles',
    'Tools',
    'Construction',
    'Home Appliances',
    'House/Shop',
    'Other',
  ];

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  bool matches(Map<String, dynamic> data) {
    final query = searchController.text.trim().toLowerCase();

    final title = (data['title'] ?? '').toString().toLowerCase();
    final location = (data['location'] ?? '').toString().toLowerCase();
    final category = (data['category'] ?? '').toString();

    final textMatches = query.isEmpty ||
        title.contains(query) ||
        location.contains(query) ||
        category.toLowerCase().contains(query);

    final categoryMatches =
        selectedCategory == 'All' || category == selectedCategory;

    return textMatches && categoryMatches;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: TextField(
            controller: searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Item ya gaon search karein',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                onPressed: () {
                  searchController.clear();
                  setState(() {});
                },
                icon: const Icon(Icons.close),
              ),
            ),
          ),
        ),
        SizedBox(
          height: 54,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text(category),
                  selected: selectedCategory == category,
                  onSelected: (_) {
                    setState(() => selectedCategory = category);
                  },
                ),
              );
            },
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: db
                .collection('listings')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text('Listings load nahi hui. Firestore rules check karein.'),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = snapshot.data?.docs ?? [];
              final filtered = docs
                  .where((doc) => matches(doc.data()))
                  .toList();

              if (filtered.isEmpty) {
                return const Center(
                  child: Text('Abhi koi rental listing nahi mili.'),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 90),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final doc = filtered[index];
                  return ListingCard(
                    listingId: doc.id,
                    data: doc.data(),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// LISTING CARD

class ListingCard extends StatelessWidget {
  final String listingId;
  final Map<String, dynamic> data;

  const ListingCard({
    super.key,
    required this.listingId,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final title = (data['title'] ?? 'Rental Item').toString();
    final category = (data['category'] ?? 'Other').toString();
    final location = (data['location'] ?? 'Location nahi di').toString();
    final description = (data['description'] ?? '').toString();
    final unit = (data['unit'] ?? 'day').toString();
    final rent = data['rent'] is num
        ? (data['rent'] as num).toDouble()
        : double.tryParse('${data['rent']}') ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFE5F3E7),
                  child: Icon(Icons.home_work, color: Colors.green),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text('Category: $category'),
            Text('Location: $location'),
            const SizedBox(height: 5),
            Text(
              '₹${rent.toStringAsFixed(0)} / $unit',
              style: const TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(description),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => sendBooking(context),
                icon: const Icon(Icons.event_available),
                label: const Text('Booking Request Bhejein'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> sendBooking(BuildContext context) async {
    final user = auth.currentUser;

    if (user == null) {
      showMessage(context, 'Pehle login karein.');
      return;
    }

    final ownerId = (data['ownerId'] ?? '').toString();

    if (ownerId.isEmpty || ownerId == user.uid) {
      showMessage(context, 'Apni hi listing book nahi kar sakte.');
      return;
    }

    try {
      await db.collection('bookings').add({
        'listingId': listingId,
        'itemTitle': data['title'] ?? 'Rental Item',
        'ownerId': ownerId,
        'customerId': user.uid,
        'customerEmail': user.email ?? '',
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        showMessage(context, 'Booking request bhej di gayi.');
      }
    } catch (e) {
      if (context.mounted) {
        showMessage(context, 'Booking error: $e');
      }
    }
  }
}

// ADD LISTING

class AddListingScreen extends StatefulWidget {
  const AddListingScreen({super.key});

  @override
  State<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends State<AddListingScreen> {
  final formKey = GlobalKey<FormState>();

  final titleController = TextEditingController();
  final locationController = TextEditingController();
  final rentController = TextEditingController();
  final descriptionController = TextEditingController();

  String category = 'Agriculture';
  String unit = 'day';
  bool loading = false;

  final categories = const [
    'Agriculture',
    'Vehicles',
    'Tools',
    'Construction',
    'Home Appliances',
    'House/Shop',
    'Other',
  ];

  @override
  void dispose() {
    titleController.dispose();
    locationController.dispose();
    rentController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  Future<void> saveListing() async {
    if (!formKey.currentState!.validate()) return;

    final user = auth.currentUser;
    if (user == null) return;

    setState(() => loading = true);

    try {
      await db.collection('listings').add({
        'title': titleController.text.trim(),
        'category': category,
        'location': locationController.text.trim(),
        'rent': double.parse(rentController.text.trim()),
        'unit': unit,
        'description': descriptionController.text.trim(),
        'ownerId': user.uid,
        'ownerEmail': user.email ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        showMessage(context, 'Rental listing publish ho gayi.');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showMessage(context, 'Save error: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nayi Rental Listing')),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Item ka naam',
                prefixIcon: Icon(Icons.inventory),
              ),
              validator: (value) =>
                  value == null || value.trim().isEmpty
                      ? 'Item ka naam likhein'
                      : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: categories
                  .map(
                    (item) => DropdownMenuItem(
                      value: item,
                      child: Text(item),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState
                  
(() => category = value);
  },
),
const SizedBox(height: 12),
DropdownButtonFormField<String>(
  value: unit,
  decoration: const InputDecoration(labelText: 'Rent Unit'),
  items: const ['Per Hour', 'Per Day', 'Per Week', 'Per Month']
      .map((item) => DropdownMenuItem(
            value: item,
            child: Text(item),
          ))
      .toList(),
  onChanged: (value) {
    if (value != null) setState(() => unit = value);
  },
),
const SizedBox(height: 12),
TextFormField(
  controller: descriptionController,
  maxLines: 4,
  decoration: const InputDecoration(
    labelText: 'Description',
    border: OutlineInputBorder(),
  ),
),
const SizedBox(height: 20),
SizedBox(
  width: double.infinity,
  child: ElevatedButton(
    onPressed: loading ? null : saveListing,
    child: loading
        ? const CircularProgressIndicator()
        : const Text('Save Listing'),
  ),
),
],
),
),
),
);
}
}

class MyListingsScreen extends StatelessWidget {
  const MyListingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Center(child: Text('Please login'));
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('listings')
          .where('ownerId', isEqualTo: user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Listings load nahi ho paayi'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Center(child: Text('Aapki koi listing nahi hai'));
        }

        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data();
            return Card(
              margin: const EdgeInsets.all(8),
              child: ListTile(
                title: Text(data['title']?.toString() ?? 'Untitled'),
                subtitle: Text(
                  '${data['location'] ?? ''} • ₹${data['rent'] ?? ''} ${data['unit'] ?? ''}',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('Delete listing?'),
                        content: const Text(
                          'Kya aap is listing ko delete karna chahte hain?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.pop(dialogContext, false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () =>
                                Navigator.pop(dialogContext, true),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true) {
                      await docs[index].reference.delete();
                    }
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class BookingsScreen extends StatelessWidget {
  const BookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Center(child: Text('Please login'));
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('customerId', isEqualTo: user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Bookings load nahi ho paayi'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Center(child: Text('Abhi koi booking nahi hai'));
        }

        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data();
            return Card(
              margin: const EdgeInsets.all(8),
              child: ListTile(
                title: Text(
                  data['listingTitle']?.toString() ?? 'Rental booking',
                ),
                subtitle: Text(
                  'Status: ${data['status']?.toString() ?? 'Pending'}',
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Center(child: Text('Please login'));
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() ?? {};

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const CircleAvatar(
              radius: 38,
              child: Icon(Icons.person, size: 42),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                data['name']?.toString() ?? user.email ?? 'User',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(child: Text(user.email ?? '')),
            const SizedBox(height: 24),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () async {
                await FirebaseAuth.instance.signOut();
              },
            ),
          ],
        );
      },
    );
  }
}

