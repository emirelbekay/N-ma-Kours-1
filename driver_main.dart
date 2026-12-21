import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';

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
  } catch (_) {
    await Firebase.initializeApp(options: kFbOptions);
  }
  runApp(KoursDriverApp());
}

String normPhone(String p) {
  String d = p.replaceAll(RegExp(r'[^0-9]'), '');
  if (d.startsWith('00222')) d = d.substring(2);
  if (d.length == 8) d = '222$d';
  return d;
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
      builder: (ctx, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child ?? const SizedBox()),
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
    _sub = FirebaseAuth.instance.authStateChanges().listen((u) {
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
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_user == null) return LoginPage();
    final email = _user!.email ?? '';
    final id = email.contains('@') ? email.split('@').first : '';
    return DriverHome(id: id);
  }
}

class LoginPage extends StatefulWidget {
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _ph = TextEditingController();
  final _pin = TextEditingController();
  bool _busy = false;
  String? _err;

  Future<void> _login() async {
    final id = normPhone(_ph.text);
    final pin = _pin.text.trim();
    if (id.length < 8 || pin.length < 6) {
      setState(() => _err = 'أدخل رقم الهاتف والرمز السري (6 أرقام أو أكثر).');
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
      String m = 'الرقم أو الرمز السري غير صحيح.';
      if (e.code == 'operation-not-allowed') {
        m = 'يجب تفعيل Email/Password من Firebase Console.';
      } else if (e.code == 'network-request-failed') {
        m = 'تحقق من الإنترنت.';
      }
      setState(() => _err = m);
    } catch (_) {
      setState(() => _err = 'تعذر الدخول، حاول مرة أخرى.');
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
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('النعمة كورس', textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: kPri)),
                  const Text('دخول الكابتن', textAlign: TextAlign.center, style: TextStyle(color: kMut)),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _ph,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(labelText: 'رقم الهاتف', hintText: '49144919'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _pin,
                    obscureText: true,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(labelText: 'الرمز السري'),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: kAcc, foregroundColor: kInk),
                      onPressed: _busy ? null : _login,
                      child: Text(_busy ? 'جارٍ الدخول…' : 'دخول', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    ),
                  ),
                  if (_err != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(_err!, textAlign: TextAlign.center, style: const TextStyle(color: kRed, fontWeight: FontWeight.w700)),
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
  final _db = FirebaseFirestore.instance;
  final List<StreamSubscription> _subs = [];

  Map<String, dynamic>? _drv;
  List<Map<String, dynamic>> _reqs = [];
  List<Map<String, dynamic>> _mine = [];
  int _topups = 0;
  int _com = 10;
  int _low = 30;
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
    }));
    _subs.add(_db.collection('settings').doc('main').snapshots().listen((snap) {
      if (!mounted) return;
      final d = snap.data() ?? {};
      setState(() {
        _com = (d['com'] as num?)?.toInt() ?? 10;
        _low = (d['low'] as num?)?.toInt() ?? 30;
      });
    }));
    _subs.add(_db.collection('rides').where('status', isEqualTo: 'requested').snapshots().listen((q) {
      if (!mounted) return;
      final l = q.docs.map((d) => d.data()).toList();
      l.sort((a, b) => ((b['t'] ?? 0) as num).compareTo((a['t'] ?? 0) as num));
      setState(() => _reqs = l);
    }));
    _subs.add(_db.collection('rides').where('driverId', isEqualTo: widget.id).snapshots().listen((q) {
      if (!mounted) return;
      final l = q.docs.map((d) => d.data()).toList();
      l.sort((a, b) => ((b['t'] ?? 0) as num).compareTo((a['t'] ?? 0) as num));
      setState(() => _mine = l);
    }));
    _subs.add(_db.collection('topups').where('driverId', isEqualTo: widget.id).snapshots().listen((q) {
      if (!mounted) return;
      int s = 0;
      for (final d in q.docs) {
        s += ((d.data()['amount'] ?? 0) as num).toInt();
      }
      setState(() => _topups = s);
    }));
    _subs.add(_db.collection('presence').doc(widget.id).snapshots().listen((snap) {
      if (!mounted) return;
      setState(() => _online = snap.data()?['online'] == true);
    }));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  int _cm(Map<String, dynamic> r) {
    final price = ((r['price'] ?? 0) as num).toInt();
    return price - ((price * (1 - _com / 100)).round());
  }

  int get _balance {
    int spent = 0;
    for (final r in _mine) {
      if (r['status'] == 'done' && r['cancelled'] != true) spent += _cm(r);
    }
    return _topups - spent;
  }

  Future<void> _toggleOnline() async {
    await _db.collection('presence').doc(widget.id).set({
      'id': widget.id,
      'online': !_online,
      't': DateTime.now().millisecondsSinceEpoch,
    }, SetOptions(merge: true));
  }

  Future<void> _accept(Map<String, dynamic> r) async {
    if (_drv == null || _drv!['status'] != 'active') {
      setState(() => _err = 'حسابك موقوف.');
      return;
    }
    if (_balance <= 0) {
      setState(() => _err = 'رصيدك منتهٍ، اشحن رصيدك أولاً.');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await _db.collection('rides').doc(r['id']).update({
        'status': 'accepted',
        'driver': (_drv!['name'] ?? '').toString(),
        'driverId': widget.id,
      });
    } catch (_) {
      setState(() => _err = 'تعذر قبول الطلب.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setStatus(String id, String st) async {
    await _db.collection('rides').doc(id).update({'status': st});
  }

  Future<void> _call(String phone) async {
    await launchUrl(Uri.parse('tel:+$phone'));
  }

  Future<void> _wa(String phone) async {
    await launchUrl(Uri.parse('https://wa.me/$phone'), mode: LaunchMode.externalApplication);
  }

  Widget _card({required Widget child}) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_drv == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('الحساب غير موجود في قائمة الكباتن.'),
              const SizedBox(height: 10),
              ElevatedButton(onPressed: () => FirebaseAuth.instance.signOut(), child: const Text('خروج')),
            ],
          ),
        ),
      );
    }

    final active = _drv!['status'] == 'active';
    final current = _mine.where((r) => r['status'] == 'accepted' || r['status'] == 'ongoing').toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('أهلاً ${_drv!['name'] ?? ''}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kPri)),
                    Text(_drv!['car'] ?? '', style: const TextStyle(color: kMut, fontSize: 12)),
                  ],
                ),
                TextButton(onPressed: () => FirebaseAuth.instance.signOut(), child: const Text('خروج', style: TextStyle(color: kRed))),
              ],
            ),
            _card(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('رصيدك الحالي', style: TextStyle(color: kMut, fontSize: 13)),
                      Text('$_balance أ', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: _balance <= 0 ? kRed : (_balance < _low ? kAcc : kOk))),
                    ],
                  ),
                  Column(
                    children: [
                      Switch(value: _online, activeColor: kOk, onChanged: active ? (_) => _toggleOnline() : null),
                      Text(_online ? 'متصل' : 'غير متصل', style: TextStyle(fontWeight: FontWeight.w700, color: _online ? kOk : kMut)),
                    ],
                  ),
                ],
              ),
            ),
            if (_err != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_err!, style: const TextStyle(color: kRed))),
            if (current.isNotEmpty) ...[
              const Text('رحلتك الحالية', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: kPri)),
              const SizedBox(height: 8),
              ...current.map((r) => _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('${r['from']} ← ${r['to']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        Text('السعر: ${r['price']} أ', style: const TextStyle(color: kMut)),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: kOk, foregroundColor: Colors.white),
                          onPressed: () => _setStatus(r['id'], r['status'] == 'accepted' ? 'ongoing' : 'done'),
                          child: Text(r['status'] == 'accepted' ? 'بدء الرحلة' : 'إنهاء الرحلة'),
                        ),
                        if ((r['cphone'] ?? '').toString().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(child: OutlinedButton.icon(onPressed: () => _call(r['cphone']), icon: const Icon(Icons.call), label: const Text('اتصال'))),
                              const SizedBox(width: 8),
                              Expanded(child: OutlinedButton.icon(onPressed: () => _wa(r['cphone']), icon: const Icon(Icons.chat), label: const Text('واتساب'))),
                            ],
                          ),
                        ],
                      ],
                    ),
                  )),
              const SizedBox(height: 12),
            ],
            const Text('الطلبات المتاحة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: kPri)),
            const SizedBox(height: 8),
            if (_reqs.isEmpty)
              _card(child: const Text('لا توجد طلبات جديدة حالياً.', style: TextStyle(color: kMut)))
            else
              ..._reqs.map((r) => _card(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${r['from']} ← ${r['to']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                              Text('السعر: ${r['price']} أ', style: const TextStyle(color: kMut, fontSize: 13)),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: kAcc, foregroundColor: kInk),
                          onPressed: _busy ? null : () => _accept(r),
                          child: const Text('قبول', style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}
