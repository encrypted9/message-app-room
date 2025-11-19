import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Message Boards',
      theme: ThemeData(primarySwatch: Colors.indigo),
      home: const AuthGate(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }
        if (!snapshot.hasData) return const LoginPage();
        return const BoardsPage();
      },
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({Key? key}) : super(key: key);
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailCtl = TextEditingController();
  final _passCtl = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _login() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailCtl.text.trim(),
        password: _passCtl.text.trim(),
      );
    } on FirebaseAuthException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          TextField(controller: _emailCtl, decoration: const InputDecoration(labelText: 'Email')),
          const SizedBox(height: 12),
          TextField(controller: _passCtl, decoration: const InputDecoration(labelText: 'Password'), obscureText: true),
          const SizedBox(height: 12),
          if (_error != null) 
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _loading ? null : _login, 
              child: _loading 
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                : const Text('Login')
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterPage())), 
            child: const Text('Need an account? Register')
          ),
        ]),
      ),
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({Key? key}) : super(key: key);
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _role = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _register() async {
    // Validate fields
    if (_first.text.trim().isEmpty || _last.text.trim().isEmpty || 
        _email.text.trim().isEmpty || _pass.text.trim().isEmpty) {
      setState(() => _error = 'Please fill in all required fields');
      return;
    }

    setState(() { _loading = true; _error = null; });
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _email.text.trim(),
        password: _pass.text.trim(),
      );
      final uid = cred.user!.uid;
      
      
      final userData = {
        'firstName': _first.text.trim(),
        'lastName': _last.text.trim(),
        'role': _role.text.trim().isEmpty ? 'User' : _role.text.trim(),
        'email': _email.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      };
      
      await FirebaseFirestore.instance.collection('users').doc(uid).set(userData);
      
      if (mounted) {
        
        Navigator.pop(context);
        // Show success message after navigation
        Future.delayed(const Duration(milliseconds: 300), () {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Account created and logged in successfully!'),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 2),
              )
            );
          }
        });
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _error = e.message ?? 'Authentication error occurred');
    } catch (e) {
      setState(() => _error = 'Error creating account. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(children: [
          TextField(controller: _first, decoration: const InputDecoration(labelText: 'First Name *')),
          const SizedBox(height: 12),
          TextField(controller: _last, decoration: const InputDecoration(labelText: 'Last Name *')),
          const SizedBox(height: 12),
          TextField(controller: _role, decoration: const InputDecoration(labelText: 'Role (optional)')),
          const SizedBox(height: 12),
          TextField(controller: _email, decoration: const InputDecoration(labelText: 'Email *'), keyboardType: TextInputType.emailAddress),
          const SizedBox(height: 12),
          TextField(controller: _pass, decoration: const InputDecoration(labelText: 'Password *'), obscureText: true),
          const SizedBox(height: 12),
          if (_error != null) 
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _loading ? null : _register, 
              child: _loading 
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                : const Text('Create Account')
            ),
          ),
        ]),
      ),
    );
  }
}

class BoardsPage extends StatelessWidget {
  const BoardsPage({Key? key}) : super(key: key);

  final List<Map<String,dynamic>> boards = const [
    {
      "id": "games", 
      "name": "Games", 
      "color": Color(0xFFFF6B6B),
      "image": "https://images.unsplash.com/photo-1511512578047-dfb367046420?w=400&h=300&fit=crop"
    },
    {
      "id": "business", 
      "name": "Business", 
      "color": Color(0xFF4ECDC4),
      "image": "https://images.unsplash.com/photo-1454165804606-c3d57bc86b40?w=400&h=300&fit=crop"
    },
    {
      "id": "public_health", 
      "name": "Public Health", 
      "color": Color(0xFFFFB6C1),
      "image": "https://images.unsplash.com/photo-1576091160399-112ba8d25d1d?w=400&h=300&fit=crop"
    },
    {
      "id": "study", 
      "name": "Study", 
      "color": Color(0xFF9B59B6),
      "image": "https://images.unsplash.com/photo-1456513080510-7bf3a84b82f8?w=400&h=300&fit=crop"
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select A Room'),
        elevation: 0,
      ),
      drawer: const AppDrawer(),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: boards.length,
        itemBuilder: (context, idx) {
          final b = boards[idx];
          return GestureDetector(
            onTap: () => Navigator.push(
              context, 
              MaterialPageRoute(builder: (_) => ChatPage(boardId: b['id']!, boardName: b['name']!))
            ),
            child: Container(
              margin: const EdgeInsets.only(bottom: 16),
              height: 200,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Background image
                    Image.network(
                      b['image']!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: b['color'] as Color,
                          child: Icon(
                            _getIconForBoard(b['id']!),
                            size: 80,
                            color: Colors.white.withOpacity(0.3),
                          ),
                        );
                      },
                    ),
                    // Gradient overlay
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.7),
                          ],
                        ),
                      ),
                    ),
                    // Text content
                    Positioned(
                      left: 20,
                      bottom: 20,
                      right: 20,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            b['name']!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.arrow_forward,
                              color: Colors.white,
                              size: 24,
                            ),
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
      ),
    );
  }

  IconData _getIconForBoard(String id) {
    switch (id) {
      case 'games':
        return Icons.videogame_asset;
      case 'business':
        return Icons.business_center;
      case 'public_health':
        return Icons.local_hospital;
      case 'study':
        return Icons.school;
      default:
        return Icons.chat;
    }
  }
}

class AppDrawer extends StatelessWidget {
  const AppDrawer({Key? key}) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    
    return Drawer(
      child: ListView(children: [
        DrawerHeader(
          decoration: const BoxDecoration(color: Colors.indigo),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Text('Menu', style: TextStyle(fontSize: 24, color: Colors.white, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(user?.email ?? '', style: const TextStyle(fontSize: 14, color: Colors.white70)),
            ],
          ),
        ),
        ListTile(
          leading: const Icon(Icons.message),
          title: const Text('Message Boards'), 
          onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const BoardsPage()))
        ),
        ListTile(
          leading: const Icon(Icons.person),
          title: const Text('Profile'), 
          onTap: () {
            Navigator.pop(context); // Close drawer first
            if (user != null) {
              Navigator.push(context, MaterialPageRoute(builder: (_) => ProfilePage(uid: user.uid)));
            }
          }
        ),
        ListTile(
          leading: const Icon(Icons.settings),
          title: const Text('Settings'), 
          onTap: () {
            Navigator.pop(context); // Close drawer first
            Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage()));
          }
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.logout),
          title: const Text('Logout'),
          onTap: () async {
            await FirebaseAuth.instance.signOut();
            if (context.mounted) {
              Navigator.of(context).popUntil((route) => route.isFirst);
            }
          },
        ),
      ]),
    );
  }
}

class ProfilePage extends StatefulWidget {
  final String? uid;
  const ProfilePage({Key? key, this.uid}) : super(key: key);
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _role = TextEditingController();
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      // FIX: Check if user is still authenticated
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        if (mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
        return;
      }

      final uid = widget.uid ?? currentUser.uid;
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      
      if (doc.exists) {
        final data = doc.data()!;
        _first.text = data['firstName'] ?? '';
        _last.text = data['lastName'] ?? '';
        _role.text = data['role'] ?? '';
      }
      
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Error loading profile: $e';
        });
      }
    }
  }

  Future<void> _save() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      final uid = widget.uid ?? currentUser.uid;
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'firstName': _first.text.trim(),
        'lastName': _last.text.trim(),
        'role': _role.text.trim(),
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully'))
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating profile: $e'))
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: Center(child: Text(_error!, style: const TextStyle(color: Colors.red))),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(children: [
          TextField(controller: _first, decoration: const InputDecoration(labelText: 'First Name')),
          const SizedBox(height: 12),
          TextField(controller: _last, decoration: const InputDecoration(labelText: 'Last Name')),
          const SizedBox(height: 12),
          TextField(controller: _role, decoration: const InputDecoration(labelText: 'Role')),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(onPressed: _save, child: const Text('Save Changes')),
          ),
        ]),
      ),
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ListTile(
          leading: const Icon(Icons.lock),
          title: const Text('Change Password'), 
          trailing: const Icon(Icons.arrow_forward_ios),
          onTap: () => _changePasswordDialog(context)
        ),
      ]),
    );
  }

  void _changePasswordDialog(BuildContext context) {
    final passController = TextEditingController();
    showDialog(
      context: context, 
      builder: (dialogContext) => AlertDialog(
        title: const Text('Change Password'),
        content: TextField(
          controller: passController, 
          decoration: const InputDecoration(labelText: 'New Password'), 
          obscureText: true
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext), 
            child: const Text('Cancel')
          ),
          TextButton(
            onPressed: () async {
              final user = FirebaseAuth.instance.currentUser;
              if (user != null && passController.text.trim().isNotEmpty) {
                try {
                  await user.updatePassword(passController.text.trim());
                  Navigator.pop(dialogContext);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Password changed successfully'))
                    );
                  }
                } catch (e) {
                  Navigator.pop(dialogContext);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e'))
                    );
                  }
                }
              }
            }, 
            child: const Text('Save')
          ),
        ],
      )
    );
  }
}

class ChatPage extends StatefulWidget {
  final String boardId;
  final String boardName;
  const ChatPage({Key? key, required this.boardId, required this.boardName}) : super(key: key);
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _msgCtl = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _msgCtl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Stream<QuerySnapshot<Map<String,dynamic>>> _messagesStream() {
    return FirebaseFirestore.instance
      .collection('boards')
      .doc(widget.boardId)
      .collection('messages')
      .orderBy('time', descending: false)
      .snapshots();
  }

  Future<void> _send() async {
    final text = _msgCtl.text.trim();
    if (text.isEmpty) return;
    
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final display = userDoc.exists 
        ? '${userDoc.data()!['firstName'] ?? ''} ${userDoc.data()!['lastName'] ?? ''}'.trim()
        : user.email ?? 'Unknown';

      await FirebaseFirestore.instance
        .collection('boards')
        .doc(widget.boardId)
        .collection('messages')
        .add({
          'text': text,
          'user': display,
          'uid': user.uid,
          'time': FieldValue.serverTimestamp(),
        });
      
      _msgCtl.clear();
      
      
      await Future.delayed(const Duration(milliseconds: 100));
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent + 100, 
          duration: const Duration(milliseconds: 300), 
          curve: Curves.easeOut
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sending message: $e'))
        );
      }
    }
  }

  String _formatTimestamp(Timestamp? t) {
    if (t == null) return '';
    final dt = t.toDate();
    return '${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.boardName)),
      body: Column(children: [
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
            stream: _messagesStream(),
            builder: (context, snap) {
              if (snap.hasError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: Colors.red),
                      const SizedBox(height: 16),
                      Text('Error: ${snap.error}'),
                      const SizedBox(height: 8),
                      const Text('Make sure Firestore is enabled in Firebase Console', 
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                );
              }

              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = snap.data?.docs ?? [];
              
              if (docs.isEmpty) {
                return const Center(
                  child: Text('No messages yet. Be the first to say something!',
                    style: TextStyle(color: Colors.grey),
                  ),
                );
              }

              return ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.all(8),
                itemCount: docs.length,
                itemBuilder: (context, idx) {
                  final d = docs[idx].data();
                  final text = d['text'] ?? '';
                  final userName = d['user'] ?? 'Unknown';
                  final ts = d['time'] as Timestamp?;
                  final isCurrentUser = d['uid'] == FirebaseAuth.instance.currentUser?.uid;

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 16,
                          child: Text(userName.isNotEmpty ? userName[0].toUpperCase() : '?'),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    userName, 
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isCurrentUser ? Colors.indigo : Colors.black87,
                                    )
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _formatTimestamp(ts), 
                                    style: const TextStyle(fontSize: 12, color: Colors.grey)
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(text),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
        SafeArea(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.2),
                  spreadRadius: 1,
                  blurRadius: 3,
                  offset: const Offset(0, -1),
                ),
              ],
            ),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _msgCtl,
                  decoration: const InputDecoration(
                    hintText: 'Type a message',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  maxLines: null,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _send, 
                icon: const Icon(Icons.send),
                color: Colors.indigo,
              ),
            ]),
          ),
        )
      ]),
    );
  }
}

