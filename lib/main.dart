import 'package:flutter/material.dart';
import 'model.dart';
import 'database_helper.dart';


void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _isDarkMode = false;

  void _toggleTheme(bool isDark) {
    setState(() {
      _isDarkMode = isDark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Contact App',
      theme: ThemeData(
        primaryColor: const Color(0xFF5B46E8),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF5B46E8),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        primaryColor: const Color(0xFF5B46E8),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF5B46E8),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        brightness: Brightness.dark,
      ),
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: HomeScreen(
        isDarkMode: _isDarkMode,
        onThemeChanged: _toggleTheme,
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  final bool isDarkMode;
  final ValueChanged<bool> onThemeChanged;

  const HomeScreen({
    Key? key,
    required this.isDarkMode,
    required this.onThemeChanged,
  }) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Contact> _contacts = [];
  bool _isLoading = true;
  bool _showOnlyFavorites = false;
  bool _isSearchingFavorites = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _refreshContacts();
  }

  Future<void> _refreshContacts() async {
    setState(() => _isLoading = true);
    final data = await DatabaseHelper.instance.getAllContacts(
      query: _searchController.text,
      favoritesOnly: _showOnlyFavorites,
    );
    setState(() {
      _contacts = data;
      _isLoading = false;
    });
  }

  void _toggleFavorite(Contact contact) async {
    final updated = contact.copyWith(isFavorite: !contact.isFavorite);
    await DatabaseHelper.instance.updateContact(updated);
    _refreshContacts();
  }

  void _deleteContact(int id) async {
    await DatabaseHelper.instance.deleteContact(id);

    setState(() {
      _showOnlyFavorites = false; 
    });

    _refreshContacts();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Contact deleted successfully')),
      );
    }
  }

  Future<void> _showAddFavoritePicker() async {
    final allContacts = await DatabaseHelper.instance.getAllContacts();
    final nonFavorites = allContacts.where((c) => !c.isFavorite).toList();

    if (!mounted) return;

    if (nonFavorites.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All contacts are already in your favorites!')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text(
                    'Select Contact to Add to Favorites',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: nonFavorites.length,
                    itemBuilder: (context, index) {
                      final contact = nonFavorites[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: _getAvatarColor(index),
                          child: Text(
                            _getInitials(contact.name),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(contact.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(contact.phone),
                        onTap: () {
                          Navigator.pop(context);
                          _toggleFavorite(contact);
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _getInitials(String name) {
    if (name.isEmpty) return '?';
    List<String> parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }

  Color _getAvatarColor(int index) {
    final colors = [
      const Color(0xFF7C5CFC),
      const Color(0xFF3897F0),
      const Color(0xFF50B598),
      const Color(0xFFF2994A),
      const Color(0xFFEC5D92),
      const Color(0xFF4DB6AC),
    ];
    return colors[index % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      drawer: NavigationDrawer(
        showOnlyFavorites: _showOnlyFavorites,
        onSelectAll: () {
          setState(() {
            _showOnlyFavorites = false;
            _isSearchingFavorites = false;
            _searchController.clear();
          });
          _refreshContacts();
          Navigator.pop(context);
        },
        onSelectFavorites: () {
          setState(() {
            _showOnlyFavorites = true;
            _isSearchingFavorites = false;
            _searchController.clear();
          });
          _refreshContacts();
          Navigator.pop(context);
        },
        onAddContact: () {
          Navigator.pop(context);
          _navigateToForm();
        },
        onOpenSettings: () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => SettingsScreen(
                isDarkMode: widget.isDarkMode,
                onThemeChanged: widget.onThemeChanged,
              ),
            ),
          );
        },
      ),
      appBar: AppBar(
        title: (_showOnlyFavorites && _isSearchingFavorites)
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'Search favorites...',
                  hintStyle: TextStyle(color: Colors.white70),
                  border: InputBorder.none,
                ),
                onChanged: (_) => _refreshContacts(),
              )
            : Text(_showOnlyFavorites ? 'Favorites' : 'My Contacts'),
        actions: [
          IconButton(
            icon: Icon((_showOnlyFavorites && _isSearchingFavorites) ? Icons.close : Icons.search),
            onPressed: () {
              if (_showOnlyFavorites) {
                setState(() {
                  if (_isSearchingFavorites) {
                    _searchController.clear();
                    _refreshContacts();
                  }
                  _isSearchingFavorites = !_isSearchingFavorites;
                });
              }
            },
          ),
          PopupMenuButton<String>(
            onSelected: (val) {
              if (val == 'favorites') {
                setState(() {
                  _showOnlyFavorites = !_showOnlyFavorites;
                  _isSearchingFavorites = false;
                  _searchController.clear();
                });
                _refreshContacts();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'favorites',
                child: Text(_showOnlyFavorites ? 'Show All' : 'Show Favorites'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (!_showOnlyFavorites)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => _refreshContacts(),
                decoration: InputDecoration(
                  hintText: 'Search contacts..',
                  hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 15),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 20),
                          onPressed: () {
                            _searchController.clear();
                            _refreshContacts();
                          },
                        )
                      : Icon(Icons.search, color: Colors.grey.shade400, size: 22),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  filled: true,
                  fillColor: Theme.of(context).brightness == Brightness.dark
                      ? Colors.grey.shade800
                      : Colors.grey.shade100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: primaryColor, width: 1.5),
                  ),
                ),
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _contacts.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        itemCount: _contacts.length,
                        itemBuilder: (context, index) {
                          final contact = _contacts[index];
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
                            leading: CircleAvatar(
                              radius: 22,
                              backgroundColor: _getAvatarColor(index),
                              child: Text(
                                _getInitials(contact.name),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            title: Text(
                              contact.name,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            subtitle: _showOnlyFavorites
                                ? Text(
                                    contact.phone,
                                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                                  )
                                : Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        contact.email,
                                        style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                      ),
                                      Text(
                                        contact.phone,
                                        style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                      ),
                                    ],
                                  ),
                            trailing: _showOnlyFavorites
                                ? IconButton(
                                    icon: const Icon(Icons.star, color: Colors.amber, size: 22),
                                    onPressed: () => _toggleFavorite(contact),
                                  )
                                : const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
                            onTap: () => _showContactDetails(contact),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        onPressed: () {
          if (_showOnlyFavorites) {
            _showAddFavoritePicker();
          } else {
            _navigateToForm();
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _showOnlyFavorites ? Icons.star_border : Icons.import_contacts,
              size: 80,
              color: Theme.of(context).primaryColor,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            _showOnlyFavorites ? 'No favorites yet' : 'No contacts yet',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            _showOnlyFavorites
                ? 'Tap the + button to add contacts\nfrom your list to favorites'
                : 'Add your first contact by tapping\nthe + button below',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  void _showContactDetails(Contact contact) {
    final primaryColor = Theme.of(context).primaryColor;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(0)),
      ),
      builder: (modalContext) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(modalContext),
          ),
          title: const Text('Contact Details'),
          actions: [
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                Navigator.pop(modalContext);
                _navigateToForm(contact: contact);
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () {
                _confirmDelete(contact, modalContext);
              },
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
          child: Column(
            children: [
              Center(
                child: CircleAvatar(
                  radius: 48,
                  backgroundColor: primaryColor,
                  child: Text(
                    _getInitials(contact.name),
                    style: const TextStyle(
                      fontSize: 32,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                contact.name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _buildDetailRow(
                      icon: Icons.phone,
                      title: contact.phone,
                      subtitle: 'Mobile',
                    ),
                    const SizedBox(height: 16),
                    _buildDetailRow(
                      icon: Icons.email,
                      title: contact.email,
                      subtitle: 'Email',
                    ),
                    const SizedBox(height: 16),
                    _buildDetailRow(
                      icon: Icons.location_on,
                      title: contact.address,
                      subtitle: 'Address',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, color: Colors.grey.shade700, size: 28),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _confirmDelete(Contact contact, BuildContext detailsContext) {
    showDialog(
      context: detailsContext,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        elevation: 5,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.delete_outline,
                  color: Colors.red.shade400,
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Delete Contact',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Are you sure you want to delete\n${contact.name}?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade700,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: Colors.grey.shade300),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          color: Colors.black87,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        elevation: 0,
                        backgroundColor: const Color(0xFFFF4D4D),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(dialogContext);   
                        Navigator.pop(detailsContext);  
                        _deleteContact(contact.id!);    
                      },
                      child: const Text(
                        'Delete',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToForm({Contact? contact}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ContactFormScreen(contact: contact),
      ),
    );

    if (result == true) {
      _refreshContacts();
    }
  }
}

class NavigationDrawer extends StatelessWidget {
  final bool showOnlyFavorites;
  final VoidCallback onSelectAll;
  final VoidCallback onSelectFavorites;
  final VoidCallback onAddContact;
  final VoidCallback onOpenSettings;

  const NavigationDrawer({
    super.key,
    required this.showOnlyFavorites,
    required this.onSelectAll,
    required this.onSelectFavorites,
    required this.onAddContact,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(color: primaryColor),
            accountName: const Text('My Contacts', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            accountEmail: const Text('Manage your contact'),
            currentAccountPicture: const CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.groups, size: 36, color: Color(0xFF4C4DDC)),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.contacts),
            title: const Text('All Contacts'),
            selected: !showOnlyFavorites,
            onTap: onSelectAll,
          ),
          ListTile(
            leading: const Icon(Icons.star),
            title: const Text('Favorites'),
            selected: showOnlyFavorites,
            onTap: onSelectFavorites,
          ),
          ListTile(
            leading: const Icon(Icons.person_add),
            title: const Text('Add Contact'),
            onTap: onAddContact,
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About App'),
            onTap: () {
              Navigator.pop(context);
              showAboutDialog(
                context: context,
                applicationName: 'Contact Management App',
                applicationVersion: '1.0.0',
                applicationIcon: const Icon(Icons.contacts, size: 40),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('Settings'),
            onTap: onOpenSettings,
          ),
          
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Logout'),
            onTap: () => Navigator.pop(context),
          ),
         
        ],
      ),
    );
  }
}

class ContactFormScreen extends StatefulWidget {
  final Contact? contact;
  const ContactFormScreen({super.key, this.contact});

  @override
  State<ContactFormScreen> createState() => _ContactFormScreenState();
}

class _ContactFormScreenState extends State<ContactFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _name;
  late String _phone;
  late String _email;
  late String _address;

  @override
  void initState() {
    super.initState();
    _name = widget.contact?.name ?? '';
    _phone = widget.contact?.phone ?? '';
    _email = widget.contact?.email ?? '';
    _address = widget.contact?.address ?? '';
  }

  void _saveForm() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      final newContact = Contact(
        id: widget.contact?.id,
        name: _name,
        phone: _phone,
        email: _email,
        address: _address,
        isFavorite: widget.contact?.isFavorite ?? false,
      );

      if (widget.contact == null) {
        await DatabaseHelper.instance.insertContact(newContact);
      } else {
        await DatabaseHelper.instance.updateContact(newContact);
      }

      if (mounted) Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.contact != null;
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Contact' : 'Add Contact'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _saveForm,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const SizedBox(height: 10),
              CircleAvatar(
                radius: 40,
                backgroundColor: primaryColor.withOpacity(0.1),
                child: Icon(Icons.camera_alt, size: 36, color: primaryColor),
              ),
              const SizedBox(height: 24),
              TextFormField(
                initialValue: _name,
                decoration: InputDecoration(
                  labelText: 'Name',
                  prefixIcon: const Icon(Icons.person),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Please enter a name' : null,
                onSaved: (val) => _name = val!.trim(),
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: _phone,
                decoration: InputDecoration(
                  labelText: 'Phone Number',
                  prefixIcon: const Icon(Icons.phone),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                keyboardType: TextInputType.phone,
                validator: (val) => val == null || val.trim().isEmpty ? 'Please enter a phone number' : null,
                onSaved: (val) => _phone = val!.trim(),
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: _email,
                decoration: InputDecoration(
                  labelText: 'Email',
                  prefixIcon: const Icon(Icons.email),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (val) => val == null || val.trim().isEmpty ? 'Please enter an email' : null,
                onSaved: (val) => _email = val!.trim(),
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: _address,
                decoration: InputDecoration(
                  labelText: 'Address',
                  prefixIcon: const Icon(Icons.location_on),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Please enter an address' : null,
                onSaved: (val) => _address = val!.trim(),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _saveForm,
                  child: Text(
                    isEditing ? 'Update Contact' : 'Save Contact',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  final bool isDarkMode;
  final Function(bool) onThemeChanged;

  const SettingsScreen({
    super.key,
    required this.isDarkMode,
    required this.onThemeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.palette),
            title: const Text('Theme Mode'),
            subtitle: Text(isDarkMode ? 'Dark' : 'Light'),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.brightness_6),
            title: const Text('Change Theme'),
            subtitle: const Text('Light / Dark'),
            value: isDarkMode,
            onChanged: onThemeChanged,
          ),
          const Divider(),
          const ListTile(
            leading: Icon(Icons.info),
            title: Text('About App'),
            trailing: Icon(Icons.chevron_right),
          ),
          const ListTile(
            leading: Icon(Icons.verified),
            title: Text('Version'),
            trailing: Text('1.0.0'),
          ),
        ],
      ),
    );
  }
}