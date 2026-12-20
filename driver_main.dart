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
      if (e.code == 'invalid-credential' || e.code == 'wrong-password' || e.code == 'user-not-found') {
        m = 'الرقم أو الرمز السري غير صحيح.';
      } else if (e.code == 'user-disabled') {
        m = 'الحساب موقوف، تواصل مع الإدارة.';
      } else if (e.code == 'network-request-failed') {
        m = 'تحقق من الاتصال بالإنترنت.';
      } else if (e.code == 'too-many-requests') {
        m = 'محاولات كثيرة، انتظر قليلاً.';
      }
      setState(() => _err = m);
    } catch (_) {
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
                boxShadow: const [
                  BoxShadow(color: Color(0x110E1633), blurRadius: 18, offset: Offset(0, 4)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('النعمة كورس',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: kPri)),
                  const SizedBox(height: 4),
                  const Text('تطبيق الكابتن', textAlign: TextAlign.center, style: TextStyle(color: kMut)),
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
  final List<StreamSubscription> _subs = [];

  Map<String, dynamic>? _drv;
  List<Map<String, dynamic>> _reqs = [];
  List<Map<String, dynamic>> _mine = [];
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
    }, onError: (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _err = 'تعذر قراءة بيانات الحساب، تحقق من الاتصال.';
      });
    }));

    _subs.add(_db.collection('settings').doc('main').snapshots().listen((snap) {
      if (!mounted) return;
      final d = snap.data() ?? <String, dynamic>{};
      setState(() {
        _com = (d['com'] as num?)?.toInt() ?? 10;
        _low = (d['low'] as num?)?.toInt() ?? 30;
        _open = d['open'] != false;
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
      final d = snap.data();
      setState(() => _online = d != null && d['online'] == true);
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
    final int price = ((r['price'] ?? 0) as num).toInt();
    return price - ((price * (1 - _com / 100)).round());
  }

  int get _balance {
    int spent = 0;
    for (final r in _mine) {
      if (r['status'] == 'done' && r['cancelled'] != true) {
        spent += _cm(r);
      }
    }
    return _topups - spent;
  }

  Future<void> _toggleOnline() async {
    final bool next = !_online;
    try {
      await _db.collection('presence').doc(widget.id).set({
        'id': widget.id,
        'online': next,
        't': DateTime.now().millisecondsSinceEpoch,
      }, SetOptions(merge: true));
    } catch (_) {
      setState(() => _err = 'تعذر تغيير حالة الاتصال.');
    }
  }

  Future<void> _accept(Map<String, dynamic> r) async {
    if (_drv == null || _drv!['status'] != 'active') {
      setState(() => _err = 'حسابك موقوف، تواصل مع الإدارة.');
      return;
    }
    if (_balance <= 0) {
      setState(() => _err = 'رصيدك منتهٍ، اشحن رصيدك من الإدارة أولاً.');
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
      setState(() => _err = 'تعذر قبول الطلب، حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setStatus(String rideId, String st) async {
    try {
      await _db.collection('rides').doc(rideId).update({'status': st});
    } catch (_) {
      setState(() => _err = 'تعذر تحديث حالة الرحلة.');
    }
  }

  Future<void> _call(String phone) async {
    try {
      await launchUrl(Uri.parse('tel:+$phone'));
    } catch (_) {
      setState(() => _err = 'تعذر فتح الاتصال.');
    }
  }

  Future<void> _wa(String phone) async {
    try {
      await launchUrl(Uri.parse('https://wa.me/$phone'), mode: LaunchMode.externalApplication);
    } catch (_) {
      setState(() => _err = 'تعذر فتح واتساب.');
    }
  }

  BoxDecoration _cardDeco() => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(color: Color(0x110E1633), blurRadius: 18, offset: Offset(0, 4)),
        ],
      );

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_drv == null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('لم يتم العثور على حساب الكابتن.', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => FirebaseAuth.instance.signOut(),
                  child: const Text('تسجيل الخروج'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final bool activeAccount = _drv!['status'] == 'active';
    final List<Map<String, dynamic>> current = _mine.where((r) => r['status'] == 'accepted' || r['status'] == 'ongoing').toList();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('أهلاً ${_drv!['name'] ?? ''}',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kPri)),
                      Text(_drv!['car'] ?? '', style: const TextStyle(fontSize: 12, color: kMut)),
                    ],
                  ),
                  TextButton(
                    onPressed: () => FirebaseAuth.instance.signOut(),
                    child: const Text('خروج', style: TextStyle(color: kRed, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                decoration: _cardDeco(),
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('رصيدك الحالي', style: TextStyle(color: kMut, fontSize: 13)),
                        const SizedBox(height: 4),
                        Text('$_balance أ',
                            style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: _balance <= 0 ? kRed : (_balance < _low ? kAcc : kOk))),
                      ],
                    ),
                    Column(
                      children: [
                        Switch(
                          value: _online,
                          activeColor: kOk,
                          onChanged: activeAccount ? (_) => _toggleOnline() : null,
                        ),
                        Text(_online ? 'متصل' : 'غير متصل',
                            style: TextStyle(fontWeight: FontWeight.w700, color: _online ? kOk : kMut)),
                      ],
                    ),
                  ],
                ),
              ),
              if (!activeAccount)
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEBEE),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text('حسابك موقوف حالياً من قبل الإدارة.',
                      style: TextStyle(color: kRed, fontWeight: FontWeight.w800)),
                ),
              if (_err != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_err!, style: const TextStyle(color: kRed, fontWeight: FontWeight.w800)),
                ),
              if (current.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text('رحلتك الحالية', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: kPri)),
                const SizedBox(height: 8),
                ...current.map((r) => Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: _cardDeco(),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('${r['from']} ← ${r['to']}',
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 6),
                          Text('الزبون: ${r['cname'] ?? ''} · السعر: ${r['price']} أ',
                              style: const TextStyle(color: kMut)),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: r['status'] == 'accepted'
                                      ? () => _setStatus(r['id'], 'ongoing')
                                      : () => _setStatus(r['id'], 'done'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: kOk,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                  ),
                                  child: Text(r['status'] == 'accepted' ? 'بدء الرحلة' : 'إنهاء الرحلة'),
                                ),
                              ),
                            ],
                          ),
                          if ((r['cphone'] ?? '').toString().isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _call(r['cphone'].toString()),
                                    icon: const Icon(Icons.call),
                                    label: const Text('اتصال بالزبون'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _wa(r['cphone'].toString()),
                                    icon: const Icon(Icons.chat),
                                    label: const Text('واتساب'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    )),
              ],
              const SizedBox(height: 16),
              const Text('الطلبات المتاحة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: kPri)),
              const SizedBox(height: 8),
              if (!_open)
                const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: Text('الخدمة متوقفة حالياً من الإدارة.', style: TextStyle(color: kMut)),
                ),
              if (_reqs.isEmpty)
                Container(
                  decoration: _cardDeco(),
                  padding: const EdgeInsets.all(18),
                  child: const Text('لا توجد طلبات جديدة حالياً.', style: TextStyle(color: kMut)),
                )
              else
                ..._reqs.map((r) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: _cardDeco(),
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${r['from']} ← ${r['to']}',
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                                const SizedBox(height: 4),
                                Text('الزبون: ${r['cname'] ?? ''} · السعر: ${r['price']} أ',
                                    style: const TextStyle(color: kMut, fontSize: 13)),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            onPressed: _busy ? null : () => _accept(r),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: kAcc,
                              foregroundColor: kInk,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            ),
                            child: const Text('قبول', style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                    )),
            ],
          ),
        ),
      ),
    );
  }
}
