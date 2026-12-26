
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    runApp(const GavRentalApp());
  } catch (e) {
    runApp(FirebaseErrorApp(error: e.toString()));
  }
}

class FirebaseErrorApp extends StatelessWidget {
  final String error;

  const FirebaseErrorApp({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Firebase Connection Error:\n\n$error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

class RentalItem {
  final String title;
  final String category;
  final String description;
  final String location;
  final String rent;
  final String owner;

  RentalItem({
    required this.title,
    required this.category,
    required this.description,
    required this.location,
    required this.rent,
    required this.owner,
  });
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
        scaffoldBackgroundColor: const Color(0xFFF7F9F7),
      ),
      home: const RegisterScreen(),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  final email = TextEditingController();

  bool loading = false;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    address.dispose();
    email.dispose();
    super.dispose();
  }

  Widget field(
    String label,
    TextEditingController controller,
    IconData icon, {
    TextInputType type = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return '$label bharna zaroori hai';
          }
          if (label == 'Phone Number' &&
              !RegExp(r'^[0-9]{10}$').hasMatch(value.trim())) {
            return '10 digit mobile number daalein';
          }
          if (label == 'Email' &&
              !RegExp(r'^[^@]+@[^@]+\.[^@]+$')
                  .hasMatch(value.trim())) {
            return 'Sahi email daalein';
          }
          return null;
        },
      ),
    );
  }

  Future<void> continueApp() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      await FirebaseFirestore.instance.collection('users').add({
        'name': name.text.trim(),
        'phone': phone.text.trim(),
        'address': address.text.trim(),
        'email': email.text.trim(),
        'role': 'Customer',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => RentalHome(
            userName: name.text.trim(),
            phone: phone.text.trim(),
            address: address.text.trim(),
            email: email.text.trim(),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Registration save nahi hua: $e'),
          duration: const Duration(seconds: 6),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gav Rental'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: formKey,
          child: Column(
            children: [
              const SizedBox(height: 22),
              const Icon(Icons.home_work, size: 85, color: Colors.green),
              const SizedBox(height: 12),
              const Text(
                'Gav Rental',
                style: TextStyle(fontSize: 29, fontWeight: FontWeight.bold),
              ),
              const Text('Gaon mein rental samaan aasani se paayein'),
              const SizedBox(height: 28),
              field('Full Name', name, Icons.person),
              field('Phone Number', phone, Icons.phone,
                  type: TextInputType.phone),
              field('Address', address, Icons.location_on),
              field('Email', email, Icons.email,
                  type: TextInputType.emailAddress),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: loading ? null : continueApp,
                  child: loading
                      ? const CircularProgressIndicator()
                      : const Text('Register / Aage badhein'),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Registration details Firestore mein save hongi.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RentalHome extends StatefulWidget {
  final String userName;
  final String phone;
  final String address;
  final String email;

  const RentalHome({
    super.key,
    required this.userName,
    required this.phone,
    required this.address,
    required this.email,
  });

  @override
  State<RentalHome> createState() => _RentalHomeState();
}

class _RentalHomeState extends State<RentalHome> {
  int tab = 0;
  String role = 'Customer';
  String selectedCategory = 'All';
  final List<RentalItem> items = [];

  final categories = [
    'All',
    'Agriculture',
    'Tools',
    'Vehicles',
    'Electronics',
    'Other',
  ];

  void addItem(RentalItem item) {
    setState(() {
      items.add(item);
      tab = 1;
      role = 'Owner';
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      browsePage(),
      myItemsPage(),
      profilePage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Gav Rental',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Text(
                role,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: pages[tab],
      floatingActionButton: role == 'Owner' && tab != 2
          ? FloatingActionButton.extended(
              onPressed: openAddItem,
              icon: const Icon(Icons.add),
              label: const Text('Add Rental'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (value) => setState(() => tab = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.search),
            label: 'Browse',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            label: 'My Listings',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget browsePage() {
    final visibleItems = items.where((item) {
      return selectedCategory == 'All' ||
          item.category == selectedCategory;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Namaste, ${widget.userName}!',
          style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        const Text('Aapko kya rent par chahiye?'),
        const SizedBox(height: 18),
        TextField(
          decoration: InputDecoration(
            hintText: 'Samaan ya category search karein',
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Categories',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: categories.map((category) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(category),
                  selected: selectedCategory == category,
                  onSelected: (_) {
                    setState(() => selectedCategory = category);
                  },
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Available Rental Items',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        if (visibleItems.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(22),
              child: Column(
                children: [
                  Icon(Icons.inventory_2_outlined,
                      size: 48, color: Colors.grey),
                  SizedBox(height: 10),
                  Text('Abhi koi listing available nahi hai.'),
                  Text(
                    'Owner jab item add karega, yahan dikhega.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        ...visibleItems.map((item) => itemCard(item)),
      ],
    );
  }

  Widget itemCard(RentalItem item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          backgroundColor: Colors.green.shade100,
          child: const Icon(Icons.home_work, color: Colors.green),
        ),
        title: Text(
          item.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${item.category}\n${item.location}\n₹${item.rent} / day',
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () => showItemDetails(item),
      ),
    );
  }

  void showItemDetails(RentalItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(22),
        child: Wrap(
          runSpacing: 12,
          children: [
            Text(
              item.title,
              style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold),
            ),
            Text('Category: ${item.category}'),
            Text('Rent: ₹${item.rent} / day'),
            Text('Location: ${item.location}'),
            Text('Owner: ${item.owner}'),
            Text('Description: ${item.description}'),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Booking abhi demo hai. Online send nahi hoti.',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.calendar_month),
                label: const Text('Booking Request'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget myItemsPage() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'My Rental Listings',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(28),
              child: Text('Aapne abhi koi item add nahi kiya hai.'),
            ),
          ),
        ...items.map((item) => itemCard(item)),
        if (role == 'Owner')
          const Card(
            child: ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('Listing fee: ₹99'),
              subtitle: Text(
                'Ye demo screen hai. Abhi koi payment nahi li jaati.',
              ),
            ),
          ),
      ],
    );
  }

  Widget profilePage() {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const CircleAvatar(
          radius: 42,
          child: Icon(Icons.person, size: 48),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            widget.userName,
            style: const TextStyle(
                fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 22),
        profileTile(Icons.phone, widget.phone),
        profileTile(Icons.location_on, widget.address),
        profileTile(Icons.email, widget.email),
        const SizedBox(height: 18),
        const Text(
          'Account Type',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(
              value: 'Customer',
              label: Text('Customer'),
              icon: Icon(Icons.search),
            ),
            ButtonSegment(
              value: 'Owner',
              label: Text('Owner'),
              icon: Icon(Icons.store),
            ),
          ],
          selected: {role},
          onSelectionChanged: (value) {
            setState(() => role = value.first);
          },
        ),
        const SizedBox(height: 12),
        const Text(
          'Profile details registration ke samay Firestore mein save hui hain.',
          style: TextStyle(color: Colors.grey),
        ),
      ],
    );
  }

  Widget profileTile(IconData icon, String value) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: Colors.green),
        title: Text(value),
      ),
    );
  }

  void openAddItem() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddItemScreen(
          ownerName: widget.userName,
          onSave: (item) {
            addItem(item);
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Demo listing add ho gayi!'),
              ),
            );
          },
        ),
      ),
    );
  }
}

class AddItemScreen extends StatefulWidget {
  final String ownerName;
  final ValueChanged<RentalItem> onSave;

  const AddItemScreen({
    super.key,
    required this.ownerName,
    required this.onSave,
  });

  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  final formKey = GlobalKey<FormState>();
  final title = TextEditingController();
  final description = TextEditingController();
  final location = TextEditingController();
  final rent = TextEditingController();

  String category = 'Agriculture';

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    location.dispose();
    rent.dispose();
    super.dispose();
  }

  Widget input(
    String label,
    TextEditingController controller, {
    int lines = 1,
    TextInputType type = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        maxLines: lines,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        validator: (value) =>
            value == null || value.trim().isEmpty
                ? 'Ye field bharein'
                : null,
      ),
    );
  }

  void save() {
    if (!formKey.currentState!.validate()) return;

    widget.onSave(
      RentalItem(
        title: title.text.trim(),
        category: category,
        description: description.text.trim(),
        location: location.text.trim(),
        rent: rent.text.trim(),
        owner: widget.ownerName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Rental Item')),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'Apna item rent par dein',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 18),
            input('Item Name', title),
            DropdownButtonFormField<String>(
              value: category,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: const [
                'Agriculture',
                'Tools',
                'Vehicles',
                'Electronics',
                'Other',
              ].map((value) {
                return DropdownMenuItem(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) setState(() => category = value);
              },
            ),
            const SizedBox(height: 14),
            input('Description', description, lines: 3),
            input('Village / Location', location),
            input('Rent per day (₹)', rent, type: TextInputType.number),
            const Card(
              child: ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('Owner listing fee: ₹99'),
                subtitle: Text(
                  'Listing fee ka real payment abhi active nahi hai.',
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
      
