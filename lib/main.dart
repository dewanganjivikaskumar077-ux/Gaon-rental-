
import 'package:flutter/material.dart';

void main() {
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
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
        ),
        useMaterial3: true,
      ),
      home: const RegisterScreen(),
    );
  }
}

// REGISTRATION SCREEN

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final emailController = TextEditingController();

  final formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    emailController.dispose();
    super.dispose();
  }

  Widget inputField(
    String label,
    TextEditingController controller,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return '$label भरना जरूरी है';
          }

          if (label == 'Phone Number' &&
              !RegExp(r'^[0-9]{10}$').hasMatch(value.trim())) {
            return '10 अंकों का मोबाइल नंबर डालें';
          }

          if (label == 'Email' &&
              !RegExp(r'^[^@]+@[^@]+\.[^@]+$')
                  .hasMatch(value.trim())) {
            return 'सही Email डालें';
          }

          return null;
        },
      ),
    );
  }

  void register() {
    if (formKey.currentState!.validate()) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => HomeScreen(
            name: nameController.text.trim(),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: formKey,
              child: Column(
                children: [
                  const Icon(
                    Icons.home_work,
                    size: 75,
                    color: Colors.green,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'GAV RENTAL',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'गाँव में सामान किराए पर लें और दें',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    'अपना अकाउंट बनाएँ',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  inputField(
                    'Full Name',
                    nameController,
                    Icons.person,
                  ),
                  inputField(
                    'Phone Number',
                    phoneController,
                    Icons.phone,
                    keyboardType: TextInputType.phone,
                  ),
                  inputField(
                    'Address',
                    addressController,
                    Icons.location_on,
                  ),
                  inputField(
                    'Email',
                    emailController,
                    Icons.email,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: register,
                      child: const Text(
                        'Register',
                        style: TextStyle(fontSize: 18),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Gav Rental - आपका अपना किराया प्लेटफॉर्म',
                    textAlign: TextAlign.center,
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

// HOME SCREEN

class HomeScreen extends StatelessWidget {
  final String name;

  const HomeScreen({
    super.key,
    required this.name,
  });

  @override
  Widget build(BuildContext context) {
    final categories = [
      'कृषि उपकरण',
      'ट्रैक्टर',
      'मकान और कमरे',
      'वाहन',
      'इलेक्ट्रॉनिक्स',
      'कार्यक्रम का सामान',
      'निर्माण उपकरण',
      'अन्य सामान',
    ];

    final icons = [
      Icons.agriculture,
      Icons.trending_up,
      Icons.house,
      Icons.directions_car,
      Icons.electrical_services,
      Icons.event,
      Icons.construction,
      Icons.category,
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Gav Rental',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'नमस्ते, $name 👋',
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'आपको क्या चाहिए?',
              style: TextStyle(fontSize: 17),
            ),
            const SizedBox(height: 20),

            // OWNER OPTION

            Card(
              color: Colors.green.shade50,
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Colors.green,
                  child: Icon(
                    Icons.add_business,
                    color: Colors.white,
                  ),
                ),
                title: const Text(
                  'सामान किराए पर दें',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  'अपना सामान लिस्ट करें',
                ),
                trailing: const Icon(Icons.arrow_forward),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AddListingScreen(),
                    ),
                  );
                },
              ),
            ),

            // CUSTOMER OPTION

            Card(
              color: Colors.orange.shade50,
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Colors.orange,
                  child: Icon(
                    Icons.search,
                    color: Colors.white,
                  ),
                ),
                title: const Text(
                  'सामान किराए पर लें',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  'अपने काम का सामान खोजें',
                ),
                trailing: const Icon(Icons.arrow_forward),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BrowseScreen(),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'सामान की श्रेणियाँ',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 16),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: categories.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 1.15,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemBuilder: (context, index) {
                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => BrowseScreen(
                            category: categories[index],
                          ),
                        ),
                      );
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          icons[index],
                          size: 42,
                          color: Colors.green,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          categories[index],
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ADD RENTAL LISTING SCREEN

class AddListingScreen extends StatefulWidget {
  const AddListingScreen({super.key});

  @override
  State<AddListingScreen> createState() =>
      _AddListingScreenState();
}

class _AddListingScreenState extends State<AddListingScreen> {
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final rentController = TextEditingController();
  final locationController = TextEditingController();

  String category = 'कृषि उपकरण';

  final categories = [
    'कृषि उपकरण',
    'ट्रैक्टर',
    'मकान और कमरे',
    'वाहन',
    'इलेक्ट्रॉनिक्स',
    'कार्यक्रम का सामान',
    'निर्माण उपकरण',
    'अन्य सामान',
  ];

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    rentController.dispose();
    locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('सामान लिस्ट करें'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'सामान का नाम',
                prefixIcon: Icon(Icons.inventory),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: category,
              decoration: const InputDecoration(
                labelText: 'श्रेणी',
                border: OutlineInputBorder(),
              ),
              items: categories.map((item) {
                return DropdownMenuItem(
                  value: item,
                  child: Text(item),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    category = value;
                  });
                }
              },
            ),

            const SizedBox(height: 16),

            TextField(
              controller: descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'सामान की जानकारी',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 16),

            TextField(
              controller: rentController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'किराया ₹',
                prefixIcon: Icon(Icons.currency_rupee),
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 16),

            TextField(
              controller: locationController,
              decoration: const InputDecoration(
                labelText: 'गाँव / स्थान',
                prefixIcon: Icon(Icons.location_on),
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                onPressed: () {
                  if (titleController.text.trim().isEmpty ||
                      rentController.text.trim().isEmpty ||
                      locationController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('जरूरी जानकारी भरें'),
                      ),
                    );
                    return;
                  }

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'यह Demo है। Listing अभी सेव नहीं हुई है।',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.add),
                label: const Text('सामान लिस्ट करें'),
              ),
            ),

            const SizedBox(height: 16),

            const Text(
              'Listing शुल्क: ₹99 / 30 दिन\n'
              'अभी Demo UI है, वास्तविक Listing नहीं बनती।',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// BROWSE SCREEN

class BrowseScreen extends StatelessWidget {
  final String? category;

  const BrowseScreen({
    super.key,
    this.category,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(category ?? 'सामान खोजें'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.search,
                size: 80,
                color: Colors.green,
              ),
              const SizedBox(height: 20),
              const Text(
                'किराए का सामान',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'अभी कोई सामान उपलब्ध नहीं है।\n'
                'सामान की वास्तविक Listing के लिए\n'
                'डेटाबेस और Backend जोड़ना होगा।',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text('वापस जाएँ'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
