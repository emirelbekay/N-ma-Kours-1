import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

const FirebaseOptions kFbOptions = FirebaseOptions(
  apiKey: 'AIzaSyCrzEkjlSElVo8mLXhIYD8M0FFwhu-LxuA',
  authDomain: 'nema-kours.firebaseapp.com',
  projectId: 'nema-kours',
  storageBucket: 'nema-kours.firebasestorage.app',
  messagingSenderId: '225649832879',
  appId: '1:225649832879:web:15fc3ea3376d0a0dc0f55a',
);

const Color kBg = Color(0xFFF1E9D6);
const Color kInk = Color(0xFF1C2036);
const Color kPri = Color(0xFF1F2A5A);
const Color kAcc = Color(0xFFE3A72F);
const Color kMut = Color(0xFF6D6A60);
const Color kOk = Color(0xFF2E7D5B);
const Color kRed = Color(0xFFC0392B);
const Color kLine = Color(0xFFE4DCC6);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (e) {
    await Firebase.initializeApp(options: kFbOptions);
  }
  runApp(KoursDriverApp());
}

class KoursDriverApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'النعمة كورس – الكابتن',
      theme: ThemeData(
        scaffoldBackgroundColor: kBg,
        primaryColor: kPri,
        colorScheme: const ColorScheme.light(primary: kPri, secondary: kAcc),
      ),
      builder: (BuildContext ctx, Widget? child) =>
          Directionality(textDirection: TextDirection.rtl, child: child ?? const SizedBox.shrink()),
      home: AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<User?>? _sub;
  User? _user;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _sub = FirebaseAuth.instance.authStateChanges().listen((User? u) {
      if (!mounted) return;
      setState(() {
        _user = u;
        _loading = false;
      });
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_user == null) return LoginPage();
    final String email = _user!.email ?? '';
    final String id = email.contains('@') ? email.split('@').first : '';
    return DriverHome(id: id);
  }
}

class LoginPage extends StatefulWidget {
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _ph = TextEditingController();
  final TextEditingController _pin = TextEditingController();
  bool _busy = false;
  String? _err;

  String _norm(String p) {
    String d = p.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.startsWith('00222')) d = d.substring(2);
    if (d.length == 8) d = '222$d';
    return d;
  }

  Future<void> _login() async {
    final String id = _norm(_ph.text);
    final String pin = _pin.text.trim();
    if (id.length < 8 || pin.length < 6) {
      setState(() => _err = 'أدخل رقم الهاتف والرمز السري.');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: '$id@nemakours.app',
        password: pin,
      );
    } on FirebaseAuthException catch (e) {
      String m = 'تعذر تسجيل الدخول.';
      if (e.code == 'invalid-credential' ||
          e.code == 'wrong-password' ||
          e.code == 'user-not-found') {
        m = 'الرقم أو الرمز السري غير صحيح.';
      } else if (e.code == 'user-disabled') {
        m = 'الحساب موقوف، تواصل مع الإدارة.';
      } else if (e.code == 'network-request-failed') {
        m = 'تحقق من الاتصال بالإنترنت.';
      } else if (e.code == 'too-many-requests') {
        m = 'محاولات كثيرة، انتظر قليلاً.';
      }
      setState(() => _err = m);
    } catch (e) {
      setState(() => _err = 'تعذر تسجيل الدخول، حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: const <BoxShadow>[
                  BoxShadow(color: Color(0x110E1633), blurRadius: 18, offset: Offset(0, 4)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const Text('النعمة كورس',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: kPri)),
                  const SizedBox(height: 4),
                  const Text('تطبيق الكابتن',
                      textAlign: TextAlign.center, style: TextStyle(color: kMut)),
                  const SizedBox(height: 20),
                  const Text('رقم الهاتف', style: TextStyle(fontSize: 13, color: kMut)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _ph,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      hintText: '49144919',
                      filled: true,
                      fillColor: const Color(0xFFFAF6EA),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: kLine, width: 1.5),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: kPri, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('الرمز السري', style: TextStyle(fontSize: 13, color: kMut)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _pin,
                    obscureText: true,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      hintText: '••••••',
                      filled: true,
                      fillColor: const Color(0xFFFAF6EA),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: kLine, width: 1.5),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: kPri, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _busy ? null : _login,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kAcc,
                        foregroundColor: kInk,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      child: Text(_busy ? 'جارٍ الدخول…' : 'دخول'),
                    ),
                  ),
                  if (_err != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(_err!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: kRed, fontWeight: FontWeight.w700)),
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

class DriverHome extends StatefulWidget {
  final String id;
  DriverHome({Key? key, required this.id}) : super(key: key);

  @override
  State<DriverHome> createState() => _DriverHomeState();
}

class _DriverHomeState extends State<DriverHome> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final List<StreamSubscription> _subs = <StreamSubscription>[];

  Map<String, dynamic>? _drv;
  List<Map<String, dynamic>> _reqs = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _mine = <Map<String, dynamic>>[];
  int _topups = 0;
  int _com = 10;
  int _low = 30;
  bool _open = true;
  bool _online = false;
  bool _loading = true;
  bool _busy = false;
  String? _err;

  @override
  void initState() {
    super.initState();

    _subs.add(_db.collection('drivers').doc(widget.id).snapshots().listen((snap) {
      if (!mounted) return;
      setState(() {
        _drv = snap.data();
        _loading = false;
      });
    }, onError: (Object e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _err = 'تعذر قراءة بيانات الحساب، تحقق من الاتصال.';
      });
    }));

    _subs.add(_db.collection('settings').doc('main').snapshots().listen((snap) {
      if (!mounted) return;
      final Map<String, dynamic> d = snap.data() ?? <String, dynamic>{};
      setState(() {
        _com = (d['com'] as num?)?.toInt() ?? 10;
        _low = (d['low'] as num?)?.toInt() ?? 30;
        _open = d['open'] != false;
      });
    }));

    _subs.add(
        _db.collection('rides').where('status', isEqualTo: 'requested').snapshots().listen((q) {
      if (!mounted) return;
      final List<Map<String, dynamic>> l = q.docs.map((d) => d.data()).toList();
      l.sort((a, b) =>
          ((b['t'] ?? 0) as num).compareTo((a['t'] ?? 0) as num));
      setState(() => _reqs = l);
    }));

    _subs.add(
        _db.collection('rides').where('driverId', isEqualTo: widget.id).snapshots().listen((q) {
      if (!mounted) return;
      setState(() => _mine = q.docs.map((d) => d.data()).toList());
    }));

    _subs.add(
        _db.collection('topups').where('driverId', isEqualTo: widget.id).snapshots().listen((q) {
      if (!mounted) return;
      int s = 0;
      for (final QueryDocumentSnapshot d in q
